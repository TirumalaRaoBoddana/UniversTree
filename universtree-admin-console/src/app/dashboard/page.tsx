'use client';

import { useEffect, useState } from 'react';
import { collection, query, where, onSnapshot, orderBy, limit, getCountFromServer } from 'firebase/firestore';
import { db } from '@/lib/firebase';
import { useRouter } from 'next/navigation';
import { Search, Filter, Loader2, ChevronRight, Building, CheckCircle2, Clock, AlertCircle, ChevronDown, XCircle, RefreshCw } from 'lucide-react';
import { CollegeRegistration } from '@/lib/types';

export default function DashboardPage() {
  const [applications, setApplications] = useState<CollegeRegistration[]>([]);
  const [loading, setLoading] = useState(true);
  const [metricsLoading, setMetricsLoading] = useState(true); // FIX: Separate metric loading state
  const [searchQuery, setSearchQuery] = useState('');
  const [statusFilter, setStatusFilter] = useState<string>('actionable');

  // Dynamic Pagination Limits
  const [limitCount, setLimitCount] = useState(50);
  const [hasMore, setHasMore] = useState(false);

  const [metrics, setMetrics] = useState({
    pending: 0,
    underReview: 0,
    changesRequested: 0,
    approved: 0,
    rejected: 0,
  });

  const router = useRouter();

  const parseTimestampMillis = (val: any): number => {
    if (!val) return 0;
    if (typeof val.toMillis === 'function') return val.toMillis();

    // Handle serialized Firestore timestamps stripped of methods during Next.js SSR
    if (val._seconds !== undefined) return val._seconds * 1000;
    if (val.seconds !== undefined) return val.seconds * 1000;

    if (typeof val === 'number') return val;
    const parsed = Date.parse(String(val));
    return isNaN(parsed) ? 0 : parsed;
  };

  const formatShortDate = (val: any): string => {
    const ms = parseTimestampMillis(val);
    if (!ms) return 'Recent';
    return new Date(ms).toLocaleDateString('en-US', {
      month: 'short',
      day: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
    });
  };

  // FIX: Isolated fetchMetrics with independent loading state (runs once on mount)
  // Prevents redundant queries and eliminates the zero-value flash on metric cards.
  useEffect(() => {
    const fetchMetrics = async () => {
      try {
        const colRef = collection(db, 'college_registration_requests');
        const [p, r, c, a, rej] = await Promise.all([
          getCountFromServer(query(colRef, where('status', 'in', ['submitted', 'resubmitted']))),
          getCountFromServer(query(colRef, where('status', '==', 'under_review'))),
          getCountFromServer(query(colRef, where('status', '==', 'additional_information_required'))),
          getCountFromServer(query(colRef, where('status', '==', 'approved'))),
          getCountFromServer(query(colRef, where('status', '==', 'rejected'))),
        ]);

        setMetrics({
          pending: p.data().count,
          underReview: r.data().count,
          changesRequested: c.data().count,
          approved: a.data().count,
          rejected: rej.data().count,
        });
      } catch (err) {
        console.error('Metric aggregation failed:', err);
      } finally {
        setMetricsLoading(false);
      }
    };

    fetchMetrics();
  }, []);

  // Real-time data sync for the queue table
  useEffect(() => {
    setLoading(true);
    const colRef = collection(db, 'college_registration_requests');
    let q;

    if (statusFilter === 'actionable') {
      q = query(colRef, where('status', 'in', ['submitted', 'resubmitted', 'under_review']), orderBy('updatedAt', 'desc'), limit(limitCount + 1));
    } else if (statusFilter === 'new_submissions') {
      q = query(colRef, where('status', 'in', ['submitted', 'resubmitted']), orderBy('updatedAt', 'desc'), limit(limitCount + 1));
    } else if (statusFilter !== 'all') {
      q = query(colRef, where('status', '==', statusFilter), orderBy('updatedAt', 'desc'), limit(limitCount + 1));
    } else {
      q = query(colRef, orderBy('updatedAt', 'desc'), limit(limitCount + 1));
    }

    const unsubscribe = onSnapshot(
      q,
      (snapshot) => {
        const rawDocs = snapshot.docs;
        setHasMore(rawDocs.length > limitCount);

        const docs = rawDocs.slice(0, limitCount).map((doc) => ({
          id: doc.id,
          ...doc.data(),
        })) as CollegeRegistration[];

        docs.sort((a, b) => parseTimestampMillis(b.updatedAt) - parseTimestampMillis(a.updatedAt));
        setApplications(docs);
        setLoading(false);
      },
      (error) => {
        console.error('Queue snapshot error:', error);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, [statusFilter, limitCount]);

  const filteredApplications = applications.filter((app) => {
    if (statusFilter === 'all' && app.status === 'draft') return false;

    const q = searchQuery.trim().toLowerCase();
    if (!q) return true;

    return (
      (app.institution?.name?.toLowerCase().includes(q) ?? false) ||
      (app.institution?.shortName?.toLowerCase().includes(q) ?? false) ||
      (app.requestId?.toLowerCase().includes(q) ?? false) ||
      (app.representative?.email?.toLowerCase().includes(q) ?? false) ||
      (app.representative?.fullName?.toLowerCase().includes(q) ?? false) ||
      (app.institution?.officialDomain?.toLowerCase().includes(q) ?? false)
    );
  });

  return (
    <div className="mx-auto max-w-7xl space-y-8">
      {/* Clickable Metric Cards with Loading Skeletons */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-4">
        <MetricCard
          title="New & Resubmitted"
          count={metrics.pending}
          isLoading={metricsLoading}
          active={statusFilter === 'new_submissions'}
          onClick={() => { setStatusFilter('new_submissions'); setLimitCount(50); }}
          icon={<Building size={20} />}
          color="bg-blue-50 text-blue-600 border-blue-200"
        />
        <MetricCard
          title="Under Review"
          count={metrics.underReview}
          isLoading={metricsLoading}
          active={statusFilter === 'under_review'}
          onClick={() => { setStatusFilter('under_review'); setLimitCount(50); }}
          icon={<Clock size={20} />}
          color="bg-amber-50 text-amber-600 border-amber-200"
        />
        <MetricCard
          title="Changes Requested"
          count={metrics.changesRequested}
          isLoading={metricsLoading}
          active={statusFilter === 'additional_information_required'}
          onClick={() => { setStatusFilter('additional_information_required'); setLimitCount(50); }}
          icon={<AlertCircle size={20} />}
          color="bg-purple-50 text-purple-600 border-purple-200"
        />
        <MetricCard
          title="Approved"
          count={metrics.approved}
          isLoading={metricsLoading}
          active={statusFilter === 'approved'}
          onClick={() => { setStatusFilter('approved'); setLimitCount(50); }}
          icon={<CheckCircle2 size={20} />}
          color="bg-emerald-50 text-emerald-600 border-emerald-200"
        />
        <MetricCard
          title="Rejected"
          count={metrics.rejected}
          isLoading={metricsLoading}
          active={statusFilter === 'rejected'}
          onClick={() => { setStatusFilter('rejected'); setLimitCount(50); }}
          icon={<XCircle size={20} />}
          color="bg-red-50 text-red-600 border-red-200"
        />
      </div>

      {/* Search & Filter Controls */}
      <div className="flex flex-col md:flex-row gap-4 justify-between items-center bg-white p-5 rounded-2xl border border-slate-200 shadow-sm">
        <div className="relative group w-full md:w-[420px]">
          <div className="absolute inset-y-0 left-0 pl-3.5 flex items-center pointer-events-none">
            <Search className="h-4 w-4 text-slate-400 group-focus-within:text-brand-600 transition-colors" />
          </div>
          <input
            type="text"
            placeholder="Search institution, domain, ID, or representative..."
            className="block w-full pl-10 pr-4 py-2.5 text-sm bg-slate-50/50 hover:bg-slate-50 border border-slate-200 rounded-xl text-slate-900 placeholder:text-slate-400 focus:bg-white focus:border-brand-500 focus:ring-4 focus:ring-brand-500/10 transition-all outline-none"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
          />
        </div>

        <div className="flex items-center gap-3 w-full md:w-auto">
          <div className="relative group flex-1 md:w-72">
            <div className="absolute inset-y-0 left-0 pl-3.5 flex items-center pointer-events-none z-10">
              <Filter className="h-4 w-4 text-slate-400 group-focus-within:text-brand-600 transition-colors" />
            </div>
            <select
              className="block w-full appearance-none pl-10 pr-10 py-2.5 text-sm font-semibold bg-slate-50/50 hover:bg-slate-50 border border-slate-200 rounded-xl text-slate-700 focus:bg-white focus:border-brand-500 focus:ring-4 focus:ring-brand-500/10 transition-all outline-none cursor-pointer"
              value={statusFilter}
              onChange={(e) => { setStatusFilter(e.target.value); setLimitCount(50); }}
            >
              <option value="actionable">Actionable Queue (Pending & Review)</option>
              <option value="new_submissions">New & Resubmitted Only</option>
              <option value="submitted">Newly Submitted Only</option>
              <option value="resubmitted">Resubmitted After Corrections</option>
              <option value="under_review">Under Review</option>
              <option value="additional_information_required">Changes Requested</option>
              <option value="approved">Approved Institutions</option>
              <option value="rejected">Rejected Applications</option>
              <option value="all">All Submitted Records</option>
            </select>
            <div className="absolute inset-y-0 right-0 pr-3.5 flex items-center pointer-events-none">
              <ChevronDown className="h-4 w-4 text-slate-400" />
            </div>
          </div>
        </div>
      </div>

      {/* Applications Table */}
      <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-sm flex flex-col">
        {loading ? (
          <div className="flex items-center justify-center py-32 text-slate-500 font-medium">
            <Loader2 className="animate-spin mr-3 text-brand-600" size={24} /> Synchronizing encrypted registration records...
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-slate-200 text-left text-sm">
              <thead className="bg-slate-50/80 text-slate-500 text-xs uppercase tracking-wider font-bold">
                <tr>
                  <th className="px-6 py-4">Registration ID</th>
                  <th className="px-6 py-4">Institution & Representative</th>
                  <th className="px-6 py-4">Official Domain</th>
                  <th className="px-6 py-4">Last Updated</th>
                  <th className="px-6 py-4">Status</th>
                  <th className="px-6 py-4 text-right">Governance</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filteredApplications.map((app) => (
                  <tr
                    key={app.id}
                    onClick={() => router.push(`/dashboard/review?id=${app.id}`)}
                    className="transition-colors hover:bg-slate-50/90 group cursor-pointer"
                  >
                    <td className="px-6 py-4 font-mono text-xs font-semibold text-slate-600">
                      {app.requestId || app.id}
                    </td>
                    <td className="px-6 py-4">
                      <div className="flex items-center gap-2">
                        <span className="font-bold text-slate-900">{app.institution?.name || 'Unnamed Institution'}</span>
                        {app.institution?.shortName && (
                          <span className="text-[10px] font-bold uppercase px-2 py-0.5 rounded bg-slate-100 text-slate-600 border border-slate-200">
                            {app.institution.shortName}
                          </span>
                        )}
                      </div>
                      <div className="text-slate-500 text-xs mt-0.5">
                        {app.representative?.fullName} | {app.representative?.email}
                      </div>
                    </td>
                    <td className="px-6 py-4">
                      <span className="inline-flex items-center rounded-lg bg-slate-50 border border-slate-200 px-2.5 py-1 text-xs font-mono font-semibold text-slate-700">
                        @{app.institution?.officialDomain || 'N/A'}
                      </span>
                    </td>
                    <td className="px-6 py-4 text-xs text-slate-500 font-medium">
                      {formatShortDate(app.updatedAt || app.createdAt)}
                    </td>
                    <td className="px-6 py-4">
                      <StatusBadge status={app.status} />
                    </td>
                    <td className="px-6 py-4 text-right" onClick={(e) => e.stopPropagation()}>
                      <button
                        onClick={() => router.push(`/dashboard/review?id=${app.id}`)}
                        className="inline-flex items-center gap-1.5 rounded-xl bg-white px-4 py-2 text-xs font-bold text-brand-600 shadow-sm border border-slate-200 transition-all group-hover:bg-brand-600 group-hover:text-white group-hover:border-brand-600"
                      >
                        Inspect <ChevronRight size={15} />
                      </button>
                    </td>
                  </tr>
                ))}
                {filteredApplications.length === 0 && (
                  <tr>
                    <td colSpan={6} className="py-20 text-center text-slate-500">
                      <div className="flex flex-col items-center justify-center">
                        <Search className="h-10 w-10 text-slate-300 mb-3" />
                        <p className="text-sm font-bold text-slate-700">No applications in this view</p>
                        <p className="text-xs text-slate-400 mt-1">Switch the status filter above or clear your search query.</p>
                        {statusFilter !== 'actionable' && (
                          <button
                            onClick={() => { setStatusFilter('actionable'); setLimitCount(50); }}
                            className="mt-4 inline-flex items-center gap-1.5 text-xs font-bold text-brand-600 hover:underline"
                          >
                            <RefreshCw size={13} /> Reset to Actionable Queue
                          </button>
                        )}
                      </div>
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        )}

        {/* Pagination Trigger */}
        {!loading && hasMore && filteredApplications.length > 0 && (
          <div className="bg-slate-50 p-4 border-t border-slate-200 flex justify-center mt-auto">
            <button
              onClick={() => setLimitCount((prev) => prev + 50)}
              className="flex items-center gap-2 px-5 py-2.5 text-sm font-bold text-brand-600 bg-white border border-slate-300 rounded-xl hover:bg-slate-100 transition-colors shadow-sm cursor-pointer"
            >
              Load More Applications <ChevronDown size={16} />
            </button>
          </div>
        )}
      </div>
    </div>
  );
}

function MetricCard({
  title,
  count,
  isLoading,
  icon,
  color,
  active,
  onClick,
}: {
  title: string;
  count: number;
  isLoading: boolean;
  icon: React.ReactNode;
  color: string;
  active?: boolean;
  onClick?: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={`text-left bg-white p-5 rounded-2xl border transition-all duration-200 flex items-center gap-4 cursor-pointer ${
        active
          ? 'border-brand-600 ring-2 ring-brand-500/20 shadow-md -translate-y-0.5'
          : 'border-slate-200 shadow-sm hover:-translate-y-0.5 hover:border-slate-300'
      }`}
    >
      <div className={`p-3 rounded-xl border ${color}`}>{icon}</div>
      <div>
        <p className="text-[11px] font-bold text-slate-500 uppercase tracking-wider">{title}</p>
        {isLoading ? (
          <div className="h-8 w-12 bg-slate-100 animate-pulse rounded-lg mt-1" />
        ) : (
          <p className="text-2xl font-extrabold text-slate-900 mt-0.5">{count}</p>
        )}
      </div>
    </button>
  );
}

function StatusBadge({ status }: { status: string }) {
  const styles: Record<string, string> = {
    submitted: 'bg-blue-50 text-blue-700 border-blue-200',
    resubmitted: 'bg-indigo-50 text-indigo-700 border-indigo-200',
    under_review: 'bg-amber-50 text-amber-700 border-amber-200',
    additional_information_required: 'bg-purple-50 text-purple-700 border-purple-200',
    approved: 'bg-emerald-50 text-emerald-700 border-emerald-200',
    rejected: 'bg-red-50 text-red-700 border-red-200',
  };

  const labels: Record<string, string> = {
    submitted: 'New Submission',
    resubmitted: 'Resubmitted',
    under_review: 'Under Review',
    additional_information_required: 'Changes Requested',
    approved: 'Approved',
    rejected: 'Rejected',
  };

  const style = styles[status] || 'bg-slate-50 text-slate-700 border-slate-200';
  const label = labels[status] || status.replace(/_/g, ' ');

  return (
    <span className={`inline-flex items-center rounded-lg px-2.5 py-1 text-[11px] font-bold uppercase tracking-wider border shadow-2xs ${style}`}>
      {label}
    </span>
  );
}