export const dynamic = "force-dynamic";
export const runtime = "nodejs";

import { NextRequest, NextResponse } from "next/server";
import { initializeApp, getApps, cert } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getStorage } from "firebase-admin/storage";

// Import the key directly so Firebase cannot strip it
import { ADMIN_BASE64_KEY } from "./key";

const BUCKET_NAME = "universtree-3d91e.firebasestorage.app";
const APP_NAME = "signer-app";

function getSignerApp() {
  const apps = getApps();
  const existingApp = apps.find(app => app.name === APP_NAME);
  if (existingApp) return existingApp;

  const decodedKey = JSON.parse(
    Buffer.from(ADMIN_BASE64_KEY, 'base64').toString('utf8')
  );

  return initializeApp({
    credential: cert(decodedKey),
    storageBucket: BUCKET_NAME,
  }, APP_NAME);
}

export async function GET(request: NextRequest) {
  try {
    const authHeader = request.headers.get("authorization");
    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const token = authHeader.split("Bearer ")[1];

    // Use our dedicated signer app instance
    const signerApp = getSignerApp();
    const decodedToken = await getAuth(signerApp).verifyIdToken(token);

    if (!decodedToken.platformAdmin && decodedToken.role !== "platform_admin") {
      return NextResponse.json({ error: "Forbidden" }, { status: 403 });
    }

    const searchParams = request.nextUrl.searchParams;
    let filePath = searchParams.get("path");

    if (!filePath) {
      return NextResponse.json({ error: "File path is required" }, { status: 400 });
    }

    // Strip leading slash if one accidentally got passed in
    if (filePath.startsWith('/')) {
        filePath = filePath.substring(1);
    }

    const bucket = getStorage(signerApp).bucket();
    const file = bucket.file(filePath);

    // The SDK now has guaranteed access to the physical JSON key and will sign successfully
    const [url] = await file.getSignedUrl({
      version: "v4",
      action: "read",
      expires: Date.now() + 15 * 60 * 1000, 
    });

    return NextResponse.json({ success: true, signedUrl: url });

  } catch (error: any) {
    console.error("Secure Signing Error:", error);
    return NextResponse.json(
      { error: "Failed to generate signed URL", details: error.message },
      { status: 500 }
    );
  }
}