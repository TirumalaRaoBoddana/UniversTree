'use client';

import React, { useEffect, Suspense } from 'react';
import { useSearchParams } from 'next/navigation';
import { ShieldCheck, Download, Smartphone, ExternalLink } from 'lucide-react';

const LATEST_APK_URL =
  'https://github.com/TirumalaRaoBoddana/UniversTree/releases/latest/download/app-release.apk';

function FacultyActivationContent() {
  const searchParams = useSearchParams();
  const invitationId = searchParams.get('invitationId') || '';
  const token = searchParams.get('token') || '';
  const institutionId = searchParams.get('institutionId') || '';

  const deepLinkParams = new URLSearchParams();
  if (invitationId) deepLinkParams.set('invitationId', invitationId);
  if (token) deepLinkParams.set('token', token);
  if (institutionId) deepLinkParams.set('institutionId', institutionId);
  const deepLinkUrl = `universtree://auth/activate-faculty?${deepLinkParams.toString()}`;

  useEffect(() => {
    const isAndroid = /Android/i.test(navigator.userAgent);
    if (isAndroid && invitationId && token) {
      window.location.href = deepLinkUrl;
    }
  }, [invitationId, token, deepLinkUrl]);

  return (
    <div className="min-h-screen bg-brand-950 flex items-center justify-center p-4 sm:p-6 lg:p-8">
      <div className="w-full max-w-md bg-white rounded-3xl p-8 sm:p-10 shadow-2xl ring-1 ring-slate-200 text-center space-y-6">
        <div className="flex h-16 w-16 items-center justify-center rounded-2xl bg-brand-50 text-brand-600 mx-auto">
          <ShieldCheck size={32} strokeWidth={2.5} />
        </div>

        <div>
          <div className="inline-flex items-center gap-2 bg-brand-50 text-brand-700 text-xs font-extrabold px-3 py-1 rounded-full uppercase tracking-wider mb-3">
            <Smartphone size={14} /> Android Mobile Application
          </div>
          <h1 className="text-2xl font-extrabold text-slate-900 tracking-tight">
            Faculty &amp; HOD Activation
          </h1>
          <p className="mt-2 text-sm text-slate-500 leading-relaxed">
            You opened a faculty invitation link in a browser.{' '}
            <strong className="text-slate-800">
              Universtree runs on the native Android app.
            </strong>
          </p>
        </div>

        <div className="bg-slate-50 border border-slate-200 rounded-2xl p-4 text-left text-xs text-slate-600 space-y-1.5">
          <strong className="text-slate-900 block font-bold text-sm">
            Activation Steps:
          </strong>
          <p>1. Install the official Universtree Android APK on your phone if you have not already.</p>
          <p>2. Tap &ldquo;Open in Universtree App&rdquo; below (or re-open this link from your email on Android) to set your password and activate your account.</p>
        </div>

        <div className="space-y-3">
          {invitationId && token && (
            <a
              href={deepLinkUrl}
              className="flex w-full justify-center items-center gap-2.5 rounded-xl bg-brand-600 px-5 py-3.5 text-sm font-semibold text-white shadow-md hover:bg-brand-500 transition-all"
            >
              <ExternalLink size={18} /> Open in Universtree App
            </a>
          )}

          <a
            href={LATEST_APK_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="flex w-full justify-center items-center gap-2.5 rounded-xl border border-slate-300 bg-white px-5 py-3.5 text-sm font-semibold text-slate-800 shadow-sm hover:bg-slate-50 transition-all"
          >
            <Download size={18} /> Download Latest Android APK
          </a>
        </div>

        <div className="pt-2 text-xs text-slate-600">
          &copy; 2026 Universtree Platform Governance
        </div>
      </div>
    </div>
  );
}

export default function ActivateFacultyPage() {
  return (
    <Suspense
      fallback={
        <div className="min-h-screen bg-brand-950 flex items-center justify-center text-white font-bold">
          Loading faculty activation page...
        </div>
      }
    >
      <FacultyActivationContent />
    </Suspense>
  );
}
