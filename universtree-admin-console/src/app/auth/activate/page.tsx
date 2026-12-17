'use client';

import React, { useEffect, Suspense } from 'react';
import { useSearchParams } from 'next/navigation';
import { ShieldCheck, Download, Smartphone, ExternalLink } from 'lucide-react';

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
        <div className="flex h-16 w-16 items-center justify-center rounded-2xl bg-brand-50 text-brand-600 mx-auto">
          <ShieldCheck size={32} strokeWidth={2.5} />
        </div>

        <div>
          <div className="inline-flex items-center gap-2 bg-brand-50 text-brand-700 text-xs font-extrabold px-3 py-1 rounded-full uppercase tracking-wider mb-3">
            <Smartphone size={14} /> Android Mobile Application
          </div>
          <h1 className="text-2xl font-extrabold text-slate-900 tracking-tight">
            Institution Registration Approved
          </h1>
          <p className="mt-2 text-sm text-slate-500 leading-relaxed">
            Your college workspace is ready. Open the{' '}
            <strong className="text-slate-800">Universtree Android App</strong>{' '}
            to continue to your approved institution page.
          </p>
        </div>

        <div className="space-y-3">
          <a
            href={androidIntentUrl}
            className="flex w-full justify-center items-center gap-2.5 rounded-xl bg-emerald-600 px-5 py-3.5 text-sm font-semibold text-white shadow-md hover:bg-emerald-500 transition-all"
          >
            <ExternalLink size={18} /> Open in Universtree App
          </a>

          <a
            href={GITHUB_RELEASES_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="flex w-full justify-center items-center gap-2.5 rounded-xl bg-brand-600 px-5 py-3.5 text-sm font-semibold text-white shadow-md hover:bg-brand-500 transition-all"
          >
            <Download size={18} /> Download Android APK (GitHub Releases)
          </a>
        </div>

        <div className="bg-slate-50 border border-slate-200 rounded-2xl p-4 text-left text-xs text-slate-600 space-y-1.5">
          <strong className="text-slate-900 block font-bold text-sm">
            Instructions:
          </strong>
          <p>1. If the app is already installed on your Android phone, tap <strong>Open in Universtree App</strong>.</p>
          <p>2. If not installed yet, tap <strong>Download Android APK</strong>, install it, and sign in with your verified institutional email and password.</p>
        </div>

        <div className="pt-2 text-xs text-slate-600">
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
          Loading activation page...
        </div>
      }
    >
      <ActivationContent />
    </Suspense>
  );
}