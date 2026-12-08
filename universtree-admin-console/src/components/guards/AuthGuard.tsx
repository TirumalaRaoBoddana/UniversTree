'use client';

import { useEffect, useState } from 'react';
import { useRouter, usePathname } from 'next/navigation';
import { auth, db } from '@/lib/firebase';
import { onAuthStateChanged, signOut } from 'firebase/auth';
import { doc, getDoc } from 'firebase/firestore';
import { ShieldAlert, Loader2 } from 'lucide-react';
import toast from 'react-hot-toast';

export default function AuthGuard({ children }: { children: React.ReactNode }) {
  const [isAuthorized, setIsAuthorized] = useState<boolean | null>(null);
  const router = useRouter();
  const pathname = usePathname();

  useEffect(() => {
    let isForcedSignOut = false;

    const unsubscribe = onAuthStateChanged(auth, async (user) => {
      if (user) {
        try {
          const token = await user.getIdTokenResult(true);

          const hasClaim =
            token.claims.platformAdmin === true ||
            token.claims.role === 'super_admin' ||
            token.claims.role === 'platform_admin';

          if (hasClaim) {
            setIsAuthorized(true);
            return;
          }

          // Fallback: Check Firestore /platform_administrators/{uid} or /users/{uid}
          let isFirestoreAdmin = false;
          try {
            const adminDoc = await getDoc(doc(db, 'platform_administrators', user.uid));
            if (adminDoc.exists()) {
              isFirestoreAdmin = true;
            } else {
              const userDoc = await getDoc(doc(db, 'users', user.uid));
              if (
                userDoc.exists() &&
                (userDoc.data()?.role === 'super_admin' || userDoc.data()?.role === 'platform_admin')
              ) {
                isFirestoreAdmin = true;
              }
            }
          } catch (_) {}

          if (isFirestoreAdmin) {
            setIsAuthorized(true);
          } else {
            isForcedSignOut = true;
            setIsAuthorized(false);

            toast.error('Access Denied: Platform Administrator privileges required.');
            router.replace('/login?error=unauthorized');

            setTimeout(() => {
              signOut(auth).catch(console.error);
            }, 500);
          }
        } catch {
          setIsAuthorized(false);
          router.replace('/login');
        }
      } else {
        if (!isForcedSignOut) {
          setIsAuthorized(false);
          router.replace(`/login?returnUrl=${encodeURIComponent(pathname)}`);
        }
      }
    });

    return () => unsubscribe();
  }, [router, pathname]);

  if (isAuthorized === null) {
    return (
      <div className="flex h-screen w-screen flex-col items-center justify-center bg-slate-50">
        <Loader2 className="h-10 w-10 animate-spin text-brand-600 mb-4" />
        <div className="text-xs font-bold tracking-widest uppercase text-slate-600 animate-pulse">
          Verifying Cryptographic Admin Session...
        </div>
      </div>
    );
  }

  if (isAuthorized === false) {
    return (
      <div className="flex h-screen w-screen flex-col items-center justify-center bg-slate-50">
        <ShieldAlert className="h-16 w-16 text-red-500 mb-4" />
        <h2 className="text-xl font-bold text-slate-900">Security Boundary Enforced</h2>
        <p className="text-slate-500 mt-2 text-sm">Redirecting to authentication gateway...</p>
      </div>
    );
  }

  return <>{children}</>;
}
