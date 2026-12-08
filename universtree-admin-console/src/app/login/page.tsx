'use client';

import { useState } from 'react';
import { signInWithEmailAndPassword, signOut } from 'firebase/auth';
import { auth, db } from '@/lib/firebase';
import { doc, getDoc } from 'firebase/firestore';
import { useRouter } from 'next/navigation';
import { ShieldCheck, Loader2 } from 'lucide-react';
import toast from 'react-hot-toast';

export default function AdminLogin() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [isLoading, setIsLoading] = useState(false);
  const router = useRouter();

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    setIsLoading(true);

    try {
      const userCredential = await signInWithEmailAndPassword(auth, email, password);
      const user = userCredential.user;

      // Verify custom claims or Firestore profile BEFORE showing success toast or navigating
      const token = await user.getIdTokenResult(true);
      const hasClaim =
        token.claims.platformAdmin === true ||
        token.claims.role === 'super_admin' ||
        token.claims.role === 'platform_admin';

      let isAuthorizedAdmin = hasClaim;

      if (!isAuthorizedAdmin) {
        try {
          const adminDoc = await getDoc(doc(db, 'platform_administrators', user.uid));
          if (adminDoc.exists()) {
            isAuthorizedAdmin = true;
          } else {
            const userDoc = await getDoc(doc(db, 'users', user.uid));
            if (
              userDoc.exists() &&
              (userDoc.data()?.role === 'super_admin' || userDoc.data()?.role === 'platform_admin')
            ) {
              isAuthorizedAdmin = true;
            }
          }
        } catch (_) {}
      }

      if (!isAuthorizedAdmin) {
        await signOut(auth);
        toast.error('Access Denied: Platform Administrator privileges required.');
        setIsLoading(false);
        return;
      }

      toast.success('Authentication successful');
      router.push('/dashboard');
    } catch (err: any) {
      toast.error('Invalid credentials or unauthorized access.');
      await signOut(auth).catch(() => {});
      setIsLoading(false);
    }
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-brand-950 px-4 sm:px-6 lg:px-8">
      <div className="w-full max-w-md space-y-8 rounded-2xl bg-white p-10 shadow-2xl ring-1 ring-slate-200">
        <div className="flex flex-col items-center text-center">
          <div className="flex h-16 w-16 items-center justify-center rounded-full bg-brand-50 text-brand-600 mb-4">
            <ShieldCheck size={32} strokeWidth={2.5} />
          </div>
          <h2 className="text-3xl font-extrabold tracking-tight text-slate-900">Universtree</h2>
          <p className="mt-2 text-sm font-medium text-slate-500">Platform Administrator Console</p>
        </div>
        <form className="mt-8 space-y-6" onSubmit={handleLogin}>
          <div className="space-y-4">
            <div>
              <label className="sr-only">Email address</label>
              <input
                type="email"
                required
                className="block w-full rounded-xl border-0 py-3 px-4 text-slate-900 shadow-sm ring-1 ring-inset ring-slate-300 placeholder:text-slate-400 focus:ring-2 focus:ring-inset focus:ring-brand-600 sm:text-sm sm:leading-6 transition-all"
                placeholder="Admin Email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
              />
            </div>
            <div>
              <label className="sr-only">Password</label>
              <input
                type="password"
                required
                className="block w-full rounded-xl border-0 py-3 px-4 text-slate-900 shadow-sm ring-1 ring-inset ring-slate-300 placeholder:text-slate-400 focus:ring-2 focus:ring-inset focus:ring-brand-600 sm:text-sm sm:leading-6 transition-all"
                placeholder="Password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
              />
            </div>
          </div>
          <button
            type="submit"
            disabled={isLoading}
            className="flex w-full justify-center items-center gap-2 rounded-xl bg-brand-600 px-4 py-3 text-sm font-semibold text-white shadow-sm hover:bg-brand-500 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-brand-600 disabled:opacity-70 transition-all"
          >
            {isLoading ? <Loader2 className="animate-spin" size={18} /> : 'Secure Sign In'}
          </button>
        </form>
      </div>
    </div>
  );
}
