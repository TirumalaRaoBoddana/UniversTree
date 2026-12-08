'use client';

import React, { useEffect, useState, Suspense } from 'react';
import { useSearchParams } from 'next/navigation';
import { ShieldCheck, Download, Smartphone } from 'lucide-react';

function ActivationContent() {
  const searchParams = useSearchParams();
  const invitationId = searchParams.get('invitationId') || '';
  const token = searchParams.get('token') || '';

  useEffect(() => {
    // Attempt deep link redirect if on mobile device
    const isMobile = /Android/i.test(navigator.userAgent);
    if (isMobile && invitationId && token) {
      window.location.href = `universtree://auth/activate?invitationId=${encodeURIComponent(invitationId)}&token=${encodeURIComponent(token)}`;
    }
  }, [invitationId, token]);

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
          <h1 className="text-2xl font-extrabold text-slate-900 tracking-tight">College Administrator Activation</h1>
          <p className="mt-2 text-sm text-slate-500 leading-relaxed">
            You opened an activation link on a web browser. <strong className="text-slate-800">Universtree is a native Android Mobile Application.</strong>
          </p>
        </div>

        <div className="bg-slate-50 border border-slate-200 rounded-2xl p-4 text-left text-xs text-slate-600 space-y-1.5">
          <strong className="text-slate-900 block font-bold text-sm">📱 Activation Instructions:</strong>
          <p>1. Open this email on your Android smartphone to launch the app directly.</p>
          <p>2. Or download and install the official Android APK below on your phone.</p>
        </div>

        <a
          href="https://github.com/TirumalaRaoBoddana/UniversTree/releases"
          target="_blank"
          rel="noopener noreferrer"
          className="flex w-full justify-center items-center gap-2.5 rounded-xl bg-brand-600 px-5 py-3.5 text-sm font-semibold text-white shadow-md hover:bg-brand-500 transition-all"
        >
          <Download size={18} /> Download Android APK (v1.0)
        </a>

        <div className="pt-2 text-xs text-slate-600">
          © 2026 Universtree Platform Governance
        </div>
      </div>
    </div>
  );
}

export default function ActivatePage() {
  return (
    <Suspense fallback={<div className="min-h-screen bg-brand-950 flex items-center justify-center text-white font-bold">Loading activation page...</div>}>
      <ActivationContent />
    </Suspense>
  );
}
