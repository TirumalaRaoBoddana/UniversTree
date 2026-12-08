'use client';

import { useEffect, useState } from 'react';
import { collection, query, limit, onSnapshot } from 'firebase/firestore';
import { db } from '@/lib/firebase';
import { Building2, Search, Globe, ExternalLink, ShieldCheck, Loader2, ChevronDown } from 'lucide-react';

interface CollegeTenant {
  id: string;
  name: string;
  shortName?: string;
  domain?: string;
  website?: string;
  status?: string;
  approvedAt?: any;
}

export default function CollegesPage() {
  const [colleges, setColleges] = useState<CollegeTenant[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');

  // FIX: Dynamic Pagination Limits
  const [limitCount, setLimitCount] = useState(50);
  const [hasMore, setHasMore] = useState(false);

  // Helper to safely parse Firebase Timestamps into numbers for local sorting
  const parseTimestampMillis = (val: any): number => {
    if (!val) return 0;
    if (typeof val.toMillis === 'function') return val.toMillis();
    if (typeof val.toDate === 'function') return val.toDate().getTime();
    if (val._seconds !== undefined) return val._seconds * 1000;
    if (val.seconds !== undefined) return val.seconds * 1000;
    if (typeof val === 'number') return val;
    const parsed = Date.parse(String(val));
    return isNaN(parsed) ? 0 : parsed;
  };

  useEffect(() => {
    // Removed orderBy('createdAt') to prevent Firestore from hiding documents
    // We request limitCount + 1 to easily determine if there are more records available.
    const q = query(collection(db, 'colleges'), limit(limitCount + 1));

    const unsubscribe = onSnapshot(
      q,
      (snapshot) => {
        const rawDocs = snapshot.docs;
        setHasMore(rawDocs.length > limitCount);

        // Explicitly map snake_case Firestore fields to the camelCase interface,
        // slicing off the +1 record if it exists so we only show the requested limit.
        const data = rawDocs.slice(0, limitCount).map((doc) => {
          const raw = doc.data();
          return {
            id: doc.id,
            name: raw.name || 'Unnamed College',
            shortName: raw.short_name || raw.shortName || '',
            domain: raw.domain || raw.official_domain || '',
            website: raw.website || '',
            status: raw.status || 'ACTIVE',
            approvedAt: raw.approved_at || raw.createdAt,
          } as CollegeTenant;
        });

        // Sort locally descending by the parsed timestamp
        data.sort((a, b) => parseTimestampMillis(b.approvedAt) - parseTimestampMillis(a.approvedAt));

        setColleges(data);
        setLoading(false);
      },
      (error) => {
        console.error('Error fetching colleges:', error);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, [limitCount]); // Depend on limitCount so it re-subscribes when paginating

  const filteredColleges = colleges.filter((c) => {
    const queryStr = searchQuery.trim().toLowerCase();
    if (!queryStr) return true;
    return (
      (c.name?.toLowerCase().includes(queryStr) ?? false) ||
      (c.shortName?.toLowerCase().includes(queryStr) ?? false) ||
      (c.domain?.toLowerCase().includes(queryStr) ?? false)
    );
  });

  return (
    <div className="mx-auto max-w-7xl space-y-6 flex flex-col h-[calc(100vh-80px)]">
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 bg-white p-6 rounded-2xl border border-slate-200 shadow-2xs shrink-0">
        <div>
          <h1 className="text-2xl font-extrabold text-slate-900 tracking-tight flex items-center gap-2.5">
            <Building2 className="text-brand-600" size={26} /> Provisioned Institutions
          </h1>
          <p className="text-sm text-slate-500 mt-1">
            Directory of all active college workspaces successfully provisioned on Universtree.
          </p>
        </div>
        <div className="text-sm font-bold bg-brand-50 text-brand-700 border border-brand-200 px-4 py-2 rounded-xl">
          Loaded Tenants: {colleges.length}
        </div>
      </div>

      {/* Search Bar */}
      <div className="bg-white p-4 rounded-2xl border border-slate-200 shadow-2xs shrink-0">
        <div className="relative group w-full md:w-[420px]">
          <div className="absolute inset-y-0 left-0 pl-3.5 flex items-center pointer-events-none">
            <Search className="h-4 w-4 text-slate-400 group-focus-within:text-brand-600 transition-colors" />
          </div>
          <input
            type="text"
            placeholder="Search by institution name or domain..."
            className="block w-full pl-10 pr-4 py-2.5 text-sm bg-slate-50/50 hover:bg-slate-50 border border-slate-200 rounded-xl text-slate-900 placeholder:text-slate-400 focus:bg-white focus:border-brand-500 focus:ring-4 focus:ring-brand-500/10 transition-all outline-none"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
          />
        </div>
      </div>

      {/* Table Container - Flex 1 allows it to fill remaining space */}
      <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xs flex-1 flex flex-col min-h-0">
        {loading ? (
          <div className="flex flex-1 items-center justify-center text-slate-500 font-medium">
            <Loader2 className="animate-spin mr-3 text-brand-600" size={24} /> Loading tenant registry...
          </div>
        ) : (
          <div className="overflow-y-auto flex-1">
            <table className="min-w-full divide-y divide-slate-200 text-left text-sm">
              <thead className="bg-slate-50/80 text-slate-500 text-xs uppercase tracking-wider font-bold sticky top-0 z-10">
                <tr>
                  <th className="px-6 py-4">Institution Name</th>
                  <th className="px-6 py-4">Official Domain</th>
                  <th className="px-6 py-4">Primary Website</th>
                  <th className="px-6 py-4">Tenant Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filteredColleges.map((college) => {
                  const domain = college.domain || 'N/A';
                  return (
                    <tr key={college.id} className="hover:bg-slate-50/80 transition-colors">
                      <td className="px-6 py-4">
                        <div className="flex items-center gap-2">
                          <span className="font-bold text-slate-900">{college.name}</span>
                          {college.shortName && (
                            <span className="text-[10px] font-bold uppercase px-2 py-0.5 rounded bg-brand-50 text-brand-700 border border-brand-200">
                              {college.shortName}
                            </span>
                          )}
                        </div>
                        <span className="text-xs font-mono text-slate-400">ID: {college.id}</span>
                      </td>
                      <td className="px-6 py-4">
                        <span className="inline-flex items-center gap-1.5 font-mono text-xs font-bold text-indigo-700 bg-indigo-50 border border-indigo-200 px-2.5 py-1 rounded-lg">
                          <Globe size={13} /> @{domain}
                        </span>
                      </td>
                      <td className="px-6 py-4">
                        {college.website ? (
                          <a
                            href={college.website}
                            target="_blank"
                            rel="noreferrer"
                            className="inline-flex items-center gap-1 text-xs font-bold text-brand-600 hover:underline"
                          >
                            {college.website} <ExternalLink size={12} />
                          </a>
                        ) : (
                          <span className="text-xs text-slate-400">N/A</span>
                        )}
                      </td>
                      <td className="px-6 py-4">
                        <span className="inline-flex items-center gap-1 text-xs font-bold bg-emerald-50 text-emerald-700 border border-emerald-200 px-2.5 py-1 rounded-lg">
                          <ShieldCheck size={13} /> {college.status}
                        </span>
                      </td>
                    </tr>
                  );
                })}
                {filteredColleges.length === 0 && (
                  <tr>
                    <td colSpan={4} className="py-20 text-center text-slate-500">
                      No provisioned colleges found matching your search.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        )}

        {/* Pagination Footer */}
        {!loading && hasMore && filteredColleges.length > 0 && (
          <div className="bg-slate-50 p-4 border-t border-slate-200 flex justify-center shrink-0">
            <button
              onClick={() => setLimitCount((prev) => prev + 50)}
              className="flex items-center gap-2 px-5 py-2.5 text-sm font-bold text-brand-600 bg-white border border-slate-300 rounded-xl hover:bg-slate-100 transition-colors shadow-sm cursor-pointer"
            >
              Load More Institutions <ChevronDown size={16} />
            </button>
          </div>
        )}
      </div>
    </div>
  );
}