import type { Metadata } from 'next';
import { Inter } from 'next/font/google';
import { Toaster } from 'react-hot-toast';
import './globals.css';

const inter = Inter({ subsets: ['latin'] });

export const metadata: Metadata = {
    title: 'Universtree Admin Console',
    description: 'Secure Platform Administration',
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
    return (
        <html lang="en" className="antialiased">
            <body className={`${inter.className} bg-slate-50 text-slate-900 min-h-screen flex flex-col`}>
                <Toaster position="top-right" toastOptions={{ duration: 4000 }} />
                {children}
            </body>
        </html>
    );
}