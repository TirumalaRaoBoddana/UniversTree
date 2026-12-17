"use client";

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';

export default function ActivateFacultyFallbackPage() {
    const router = useRouter();
    const [status, setStatus] = useState<'loading' | 'missing_params' | 'ready'>('loading');
    const [invitationId, setInvitationId] = useState<string | null>(null);
    const [token, setToken] = useState<string | null>(null);

    useEffect(() => {
        const urlParams = new URLSearchParams(window.location.search);
        const id = urlParams.get('invitationId');
        const tok = urlParams.get('token');

        if (id && tok) {
            setInvitationId(id);
            setToken(tok);
            setStatus('ready');

            // Try to auto-redirect to app if it's installed (this often fails gracefully in browser, leaving them on this page)
            window.location.href = `universtree://activate-faculty?invitationId=${id}&token=${tok}`;
        } else {
            setStatus('missing_params');
        }
    }, []);

    const handleCopyLink = () => {
        if (invitationId && token) {
            const link = `universtree://activate-faculty?invitationId=${invitationId}&token=${token}`;
            navigator.clipboard.writeText(link);
            alert("App Link Copied! Paste this in your mobile browser if the buttons don't work.");
        }
    };

    if (status === 'loading') {
        return (
            <div className="min-h-screen flex items-center justify-center bg-gray-50">
                <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600"></div>
            </div>
        );
    }

    if (status === 'missing_params') {
        return (
            <div className="min-h-screen flex flex-col items-center justify-center bg-gray-50 p-6">
                <div className="bg-white p-8 rounded-2xl shadow-xl max-w-md w-full text-center">
                    <div className="w-16 h-16 bg-red-100 rounded-full flex items-center justify-center mx-auto mb-4">
                        <svg className="w-8 h-8 text-red-500" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z"></path>
                        </svg>
                    </div>
                    <h1 className="text-2xl font-bold text-gray-900 mb-2">Invalid Link</h1>
                    <p className="text-gray-600 mb-6">
                        This invitation link is missing required parameters or is invalid. Please request a new invitation from your college administrator.
                    </p>
                </div>
            </div>
        );
    }

    return (
        <div className="min-h-screen flex flex-col items-center justify-center bg-gray-50 p-6">
            <div className="bg-white p-8 rounded-2xl shadow-xl max-w-md w-full text-center">
                <div className="w-20 h-20 bg-indigo-100 rounded-2xl flex items-center justify-center mx-auto mb-6 transform rotate-3">
                    <svg className="w-10 h-10 text-indigo-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M12 6.253v13m0-13C10.832 5.477 9.246 5 7.5 5S4.168 5.477 3 6.253v13C4.168 18.477 5.754 18 7.5 18s3.332.477 4.5 1.253m0-13C13.168 5.477 14.754 5 16.5 5c1.747 0 3.332.477 4.5 1.253v13C19.832 18.477 18.247 18 16.5 18c-1.746 0-3.332.477-4.5 1.253"></path>
                    </svg>
                </div>

                <h1 className="text-2xl font-bold text-gray-900 mb-3">You've been invited!</h1>
                <p className="text-gray-600 mb-8 text-sm">
                    You have been invited to join your institution on UniversTree as a Faculty Member. Please download the mobile app to activate your profile and get started.
                </p>

                <div className="space-y-4 mb-8">
                    <a
                        href="https://play.google.com/store/apps/details?id=com.universtree.app"
                        target="_blank"
                        rel="noreferrer"
                        className="flex items-center justify-center w-full px-4 py-3 bg-gray-900 text-white rounded-xl hover:bg-gray-800 transition-colors font-medium"
                    >
                        <svg className="w-5 h-5 mr-3" viewBox="0 0 24 24" fill="currentColor">
                            <path d="M3 20.5v-17c0-.83.67-1.5 1.5-1.5.38 0 .74.15 1.01.42l11.45 11.45c.42.42.42 1.1 0 1.52L5.51 21.08A1.42 1.42 0 0 1 4.5 21.5c-.83 0-1.5-.67-1.5-1.5zm14.71-4.71-3-3 3-3 3.53 2.04c.78.45.78 1.57 0 2.02l-3.53 1.94z"/>
                        </svg>
                        Download for Android
                    </a>

                    <a
                        href="https://apps.apple.com/app/id123456789"
                        target="_blank"
                        rel="noreferrer"
                        className="flex items-center justify-center w-full px-4 py-3 bg-gray-100 text-gray-900 rounded-xl hover:bg-gray-200 transition-colors font-medium border border-gray-200"
                    >
                        <svg className="w-5 h-5 mr-3" viewBox="0 0 24 24" fill="currentColor">
                            <path d="M17.05 20.28c-.98.95-2.05.8-3.08.35-1.09-.46-2.09-.48-3.24 0-1.44.62-2.2.44-3.06-.35C2.79 15.25 3.51 7.59 9.05 7.31c1.35.07 2.29.74 3.08.8 1.18-.04 2.26-.8 3.59-.76 1.83.05 3.23.95 4.09 2.28-1.57.97-1.84 2.89-.3 3.86-.33 1.06-.82 2.1-1.49 3.05-.62.91-1.32 1.8-2.18 2.5l-1.02.04c-.38.01-1.46-.27-1.46-.27l3.77-1.49zM12.03 7.25c-.15-2.23 1.66-4.07 3.74-4.25.29 2.58-2.34 4.5-3.74 4.25z"/>
                        </svg>
                        Download for iOS
                    </a>
                </div>

                <div className="pt-6 border-t border-gray-100">
                    <p className="text-xs text-gray-500 mb-3">Already have the app installed but it didn't open?</p>
                    <button
                        onClick={handleCopyLink}
                        className="text-sm font-semibold text-indigo-600 hover:text-indigo-800"
                    >
                        Click here to copy the direct app link
                    </button>
                </div>
            </div>
        </div>
    );
}
