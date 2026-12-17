'use client';

import React, { useEffect, Suspense } from 'react';
import { useSearchParams } from 'next/navigation';
import { ShieldCheck, Download, Smartphone, ExternalLink } from 'lucide-react';

const DIRECT_APK_DOWNLOAD_URL =
  'https://github.com/TirumalaRaoBoddana/UniversTree/releases/latest/download/app-release.apk';
const GITHUB_RELEASES_URL =
  'https://github.com/TirumalaRaoBoddana/UniversTree/releases/latest';

function ActivationContent() {
  const searchParams = useSearchParams();
  const invitationId = searchParams.get('invitationId') || '';
  const token = searchParams.get('token') || '';
  const isFallback = searchParams.get('fallback') === '1';

  const query = new URLSearchParams();
  if (invitationId) query.set('invitationId', invitationId);
  if (token) query.set('token', token);
  const queryString = query.toString() ? `?${query.toString()}` : '';

  const fallbackUrl = encodeURIComponent(
    `https://universtree-3d91e.web.app/auth/activate${queryString}${queryString ? '&' : '?'}fallback=1`
  );
  const androidIntentUrl = `intent://universtree-3d91e.web.app/auth/activate${queryString}#Intent;scheme=https;package=com.universtree.app;S.browser_fallback_url=${fallbackUrl};end`;

  useEffect(() => {
    const isAndroid = /Android/i.test(navigator.userAgent);
    if (isAndroid && !isFallback) {
      window.location.href = androidIntentUrl;
    }
  }, [androidIntentUrl, isFallback]);

  return (
    <div className="min-h-screen bg-brand-950 flex items-center justify-center p-4 sm:p-6 lg:p-8">
      <div className="w-full max-w-md bg-white rounded-3xl p-8 sm:p-10 shadow-2xl ring-1 ring-slate-200 text-center space-y-6">
        <div className="flex h-16 w-16 items-center justify-center rounded-2xl bg-emerald-50 text-emerald-600 mx-auto">
          <ShieldCheck size={32} strokeWidth={2.5} />
        </div>

        <div>
          <div className="inline-flex items-center gap-2 bg-emerald-50 text-emerald-700 text-xs font-extrabold px-3 py-1 rounded-full uppercase tracking-wider mb-3">
            <Smartphone size={14} /> Institution Approved
          </div>
          <h1 className="text-2xl font-extrabold text-slate-900 tracking-tight">
            Get the Universtree App
          </h1>
          <p className="mt-2 text-sm text-slate-500 leading-relaxed">
            Your college workspace is ready. Download the latest{' '}
            <strong className="text-slate-800">Universtree Android APK</strong>{' '}
            or open the app if it&apos;s already installed.
          </p>
        </div>

        <div className="space-y-3">
          <a
            href={DIRECT_APK_DOWNLOAD_URL}
            download="app-release.apk"
            className="flex w-full justify-center items-center gap-2.5 rounded-xl bg-brand-600 px-5 py-3.5 text-sm font-semibold text-white shadow-md hover:bg-brand-500 transition-all"
          >
            <Download size={18} /> Download Latest Android APK
          </a>

          <a
            href={androidIntentUrl}
            className="flex w-full justify-center items-center gap-2.5 rounded-xl bg-emerald-600 px-5 py-3.5 text-sm font-semibold text-white shadow-md hover:bg-emerald-500 transition-all"
          >
            <ExternalLink size={18} /> Open in Universtree App
          </a>
        </div>

        <div className="bg-slate-50 border border-slate-200 rounded-2xl p-4 text-left text-xs text-slate-600 space-y-1.5">
          <strong className="text-slate-900 block font-bold text-sm">
            Quick Setup:
          </strong>
          <p>1. Tap <strong>Download Latest Android APK</strong> above to download immediately.</p>
          <p>2. Install the APK and sign in with your verified institutional email and password.</p>
        </div>

        <a
          href={GITHUB_RELEASES_URL}
          target="_blank"
          rel="noopener noreferrer"
          className="inline-block text-xs font-medium text-slate-500 hover:text-slate-800 underline"
        >
          View release notes on GitHub
        </a>

        <div className="pt-1 text-xs text-slate-600">
          © 2026 Universtree Platform Governance
        </div>
      </div>
    </div>
  );
}

export default function ActivatePage() {
  return (
    <Suspense
      fallback={
        <div className="min-h-screen bg-brand-950 flex items-center justify-center text-white font-bold">
          Loading...
        </div>
      }
    >
      <ActivationContent />
    </Suspense>
  );
}