'use client';

import React, { useState } from 'react';
import { useRouter, usePathname } from 'next/navigation';
import { signOut, getAuth } from 'firebase/auth';
import { app } from '@/lib/firebase';
import {
  LayoutDashboard,
  Building2,
  ShieldAlert,
  LogOut,
  Menu,
  X,
  Sparkles,
  ChevronRight
} from 'lucide-react';
import toast from 'react-hot-toast';

// BUG FIX: Import the AuthGuard to actually protect the dashboard routes
import AuthGuard from '@/components/guards/AuthGuard';

export default function DashboardLayout({ children }: { children: React.ReactNode }) {
  const [isMobileOpen, setIsMobileOpen] = useState(false);
  const router = useRouter();
  const pathname = usePathname();

  const handleSignOut = async () => {
    try {
      const authInstance = getAuth(app);
      await signOut(authInstance);
      toast.success('Signed out successfully.');
      router.push('/login');
    } catch (e) {
      toast.error('Failed to sign out.');
    }
  };

  const navItems = [
    { label: 'Application Queue', href: '/dashboard', icon: LayoutDashboard },
    { label: 'Institutions', href: '/dashboard/colleges', icon: Building2 },
    { label: 'Governance & Audits', href: '/dashboard/audits', icon: ShieldAlert },
  ];

  return (
    <AuthGuard>
      <div className="min-h-screen bg-slate-50 flex flex-col lg:flex-row text-slate-900">
        {/* Mobile Top Navigation Bar */}
        <header className="lg:hidden sticky top-0 z-40 bg-white/90 backdrop-blur-md border-b border-slate-200 px-4 py-3.5 flex items-center justify-between">
          <div className="flex items-center gap-2.5">
            <div className="bg-brand-600 text-white p-2 rounded-xl shadow-sm">
              <Sparkles size={18} />
            </div>
            <span className="font-extrabold text-slate-900 tracking-tight text-base">
              Universtree <span className="text-brand-600 font-semibold text-xs ml-1">Admin</span>
            </span>
          </div>
          <button
            onClick={() => setIsMobileOpen(!isMobileOpen)}
            className="p-2 text-slate-600 hover:text-slate-900 hover:bg-slate-100 rounded-xl transition-colors"
            aria-label="Toggle navigation menu"
          >
            {isMobileOpen ? <X size={22} /> : <Menu size={22} />}
          </button>
        </header>

        {/* Mobile Drawer Overlay */}
        {isMobileOpen && (
          <div
            className="fixed inset-0 z-40 bg-slate-900/60 backdrop-blur-xs lg:hidden"
            onClick={() => setIsMobileOpen(false)}
          />
        )}

        {/* Sidebar (Responsive drawer on mobile, fixed on desktop) */}
        <aside className={`
          fixed inset-y-0 left-0 z-50 w-72 bg-white border-r border-slate-200 p-6 flex flex-col justify-between transition-transform duration-300 ease-in-out lg:static lg:translate-x-0
          ${isMobileOpen ? 'translate-x-0 shadow-2xl' : '-translate-x-full'}
        `}>
          <div className="space-y-8">
            <div className="hidden lg:flex items-center gap-3 px-2">
              <div className="bg-brand-600 text-white p-2.5 rounded-xl shadow-md">
                <Sparkles size={20} />
              </div>
              <div>
                <h1 className="font-extrabold text-slate-900 text-base leading-tight">Universtree</h1>
                <p className="text-[11px] font-bold text-brand-600 uppercase tracking-wider">Platform Admin</p>
              </div>
            </div>

            <nav className="space-y-1.5 pt-2 lg:pt-0">
              {navItems.map((item) => {
                const Icon = item.icon;
                const isActive = pathname === item.href;
                return (
                  <button
                    key={item.href}
                    onClick={() => {
                      router.push(item.href);
                      setIsMobileOpen(false);
                    }}
                    className={`w-full flex items-center justify-between px-4 py-3 rounded-xl font-bold text-sm transition-all ${
                      isActive
                        ? 'bg-brand-50 text-brand-700 border border-brand-200/80 shadow-2xs'
                        : 'text-slate-600 hover:bg-slate-100 hover:text-slate-900'
                    }`}
                  >
                    <div className="flex items-center gap-3">
                      <Icon size={18} className={isActive ? 'text-brand-600' : 'text-slate-400'} />
                      {item.label}
                    </div>
                    <ChevronRight size={14} className={isActive ? 'text-brand-600 opacity-100' : 'opacity-0'} />
                  </button>
                );
              })}
            </nav>
          </div>

          <div className="pt-6 border-t border-slate-100">
            <button
              onClick={handleSignOut}
              className="w-full flex items-center gap-3 px-4 py-3 text-sm font-bold text-red-600 hover:bg-red-50 rounded-xl transition-colors"
            >
              <LogOut size={18} /> Sign Out Admin
            </button>
          </div>
        </aside>

        {/* Main Content Area */}
        <main className="flex-1 p-4 sm:p-6 lg:p-10 min-w-0 overflow-y-auto">
          {children}
        </main>
      </div>
    </AuthGuard>
  );
}