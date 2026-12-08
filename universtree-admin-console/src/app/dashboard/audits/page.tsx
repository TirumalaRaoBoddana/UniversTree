'use client';

import { useEffect, useState } from 'react';
import { collection, query, orderBy, limit, onSnapshot } from 'firebase/firestore';
import { db } from '@/lib/firebase';
import { ShieldAlert, History, Loader2, UserCheck, ChevronDown } from 'lucide-react';

interface AdminAuditLog {
  id: string;
  action: string;
  performedBy?: string;
  adminEmail?: string;
  timestamp?: any;
  metadata?: Record<string, any>;
}

export default function AuditsPage() {
  const [logs, setLogs] = useState<AdminAuditLog[]>([]);
  const [loading, setLoading] = useState(true);

  // FIX: Dynamic Pagination Limits
  const [limitCount, setLimitCount] = useState(100);
  const [hasMore, setHasMore] = useState(false);

  useEffect(() => {
    // We request limitCount + 1 to detect if there are more records available beyond the current page
    const q = query(collection(db, 'admin_audit_logs'), orderBy('timestamp', 'desc'), limit(limitCount + 1));

    const unsubscribe = onSnapshot(
      q,
      (snapshot) => {
        const rawDocs = snapshot.docs;
        setHasMore(rawDocs.length > limitCount);

        // Slice off the +1 record so we only show the requested limit
        const data = rawDocs.slice(0, limitCount).map((doc) => ({
          id: doc.id,
          ...doc.data(),
        })) as AdminAuditLog[];

        setLogs(data);
        setLoading(false);
      },
      (error) => {
        console.error('Error streaming admin audit logs:', error);
        setLoading(false);
      }
    );

    return () => unsubscribe();
  }, [limitCount]); // Depend on limitCount so it re-subscribes when paginating

  const formatTimestamp = (val: any) => {
    if (!val) return 'Recent';
    try {
      if (typeof val.toDate === 'function') return val.toDate().toLocaleString();
      return new Date(val).toLocaleString();
    } catch {
      return 'Recent';
    }
  };

  return (
    <div className="mx-auto max-w-7xl space-y-6 flex flex-col h-[calc(100vh-80px)]">
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 bg-white p-6 rounded-2xl border border-slate-200 shadow-2xs shrink-0">
        <div>
          <h1 className="text-2xl font-extrabold text-slate-900 tracking-tight flex items-center gap-2.5">
            <ShieldAlert className="text-brand-600" size={26} /> Governance & Audit Logs
          </h1>
          <p className="text-sm text-slate-500 mt-1">
            Immutable system-wide ledger recording all platform administrative operations and decisions.
          </p>
        </div>
        <div className="text-sm font-bold bg-slate-100 text-slate-700 border border-slate-200 px-4 py-2 rounded-xl flex items-center gap-2">
          <History size={16} /> Loaded Audited Events: {logs.length}
        </div>
      </div>

      <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xs flex-1 flex flex-col min-h-0">
        {loading ? (
          <div className="flex flex-1 items-center justify-center text-slate-500 font-medium">
            <Loader2 className="animate-spin mr-3 text-brand-600" size={24} /> Loading secure audit ledger...
          </div>
        ) : (
          <div className="overflow-y-auto flex-1">
            <table className="min-w-full divide-y divide-slate-200 text-left text-sm">
              <thead className="bg-slate-50/80 text-slate-500 text-xs uppercase tracking-wider font-bold sticky top-0 z-10">
                <tr>
                  <th className="px-6 py-4">Action Event</th>
                  <th className="px-6 py-4">Actor / Admin UID</th>
                  <th className="px-6 py-4">Metadata Details</th>
                  <th className="px-6 py-4 text-right">Timestamp</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {logs.map((log) => (
                  <tr key={log.id} className="hover:bg-slate-50/80 transition-colors">
                    <td className="px-6 py-4">
                      <span className="font-extrabold text-slate-900 uppercase tracking-wide text-xs bg-slate-100 border border-slate-200 px-2.5 py-1 rounded-lg">
                        {log.action.replace(/_/g, ' ')}
                      </span>
                    </td>
                    <td className="px-6 py-4">
                      <div className="flex items-center gap-1.5 text-xs font-mono font-semibold text-slate-700">
                        <UserCheck size={14} className="text-brand-600" />
                        {log.performedBy ? `${log.performedBy.slice(0, 12)}...` : 'System'}
                      </div>
                    </td>
                    <td className="px-6 py-4 text-xs text-slate-600">
                      {log.metadata && Object.keys(log.metadata).length > 0 ? (
                        <code className="bg-slate-50 border border-slate-200 px-2 py-1 rounded text-[11px] font-mono text-slate-700 block max-w-md truncate">
                          {JSON.stringify(log.metadata)}
                        </code>
                      ) : (
                        <span className="text-slate-400 italic">No additional metadata</span>
                      )}
                    </td>
                    <td className="px-6 py-4 text-right font-mono text-xs text-slate-500">
                      {formatTimestamp(log.timestamp)}
                    </td>
                  </tr>
                ))}
                {logs.length === 0 && (
                  <tr>
                    <td colSpan={4} className="py-20 text-center text-slate-500">
                      No administrative audit events recorded yet.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        )}

        {/* Pagination Footer */}
        {!loading && hasMore && logs.length > 0 && (
          <div className="bg-slate-50 p-4 border-t border-slate-200 flex justify-center shrink-0 mt-auto">
            <button
              onClick={() => setLimitCount((prev) => prev + 100)}
              className="flex items-center gap-2 px-5 py-2.5 text-sm font-bold text-brand-600 bg-white border border-slate-300 rounded-xl hover:bg-slate-100 transition-colors shadow-sm cursor-pointer"
            >
              Load Older Audit Logs <ChevronDown size={16} />
            </button>
          </div>
        )}
      </div>
    </div>
  );
}