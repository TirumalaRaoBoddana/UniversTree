'use client';

import { useState, useEffect, use } from 'react';
import { doc, onSnapshot, collection, query, orderBy } from 'firebase/firestore';
import { httpsCallable } from 'firebase/functions';
import { db, functions, auth } from '@/lib/firebase';
import { useRouter } from 'next/navigation';
import { CollegeRegistration, RequestAuditLog, ReviewChecklist } from '@/lib/types';
import {
  ArrowLeft,
  CheckCircle2,
  XCircle,
  Building,
  User,
  MapPin,
  FileText,
  Loader2,
  RefreshCcw,
  ShieldAlert,
  ExternalLink,
  X,
  Download,
  History,
  CheckSquare,
  Square,
  Globe,
  Sparkles,
} from 'lucide-react';
import toast from 'react-hot-toast';

const QUICK_NOTE_TEMPLATES = [
  'Proof of Authority letter is missing an official institutional seal or signature.',
  'Uploaded Institution Recognition document is blurry or unreadable. Please upload a clearer scan.',
  'Primary website URL does not match the official institutional email domain.',
  'Campus postal address is incomplete. Please verify the exact pin code and district.',
];

export default function ApplicationReview({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const router = useRouter();

  const [app, setApp] = useState<CollegeRegistration | null>(null);
  const [auditLogs, setAuditLogs] = useState<RequestAuditLog[]>([]);

  // FIX: Initialize as null to prevent race condition overwriting an intentionally cleared text box
  const [adminNotes, setAdminNotes] = useState<string | null>(null);

  const [checklist, setChecklist] = useState<ReviewChecklist>({
    repIdentityVerified: false,
    emailVerified: false,
    phoneVerified: false,
    institutionVerified: false,
    locationVerified: false,
    documentsVerified: false,
    finalCheckCompleted: false,
  });

  const [isApproving, setIsApproving] = useState(false);
  const [isRequestingChanges, setIsRequestingChanges] = useState(false);
  const [isRejecting, setIsRejecting] = useState(false);

  const [pendingAction, setPendingAction] = useState<'APPROVE' | 'REJECT' | 'REQUEST_CHANGES' | null>(null);

  const [viewingDocId, setViewingDocId] = useState<string | null>(null);
  const [viewingDocUrl, setViewingDocUrl] = useState<string | null>(null);
  const [viewingDocName, setViewingDocName] = useState<string | null>(null);

  useEffect(() => {
    const docRef = doc(db, 'college_registration_requests', id);

    const unsubscribeDoc = onSnapshot(
      docRef,
      async (docSnap) => {
        if (!docSnap.exists()) {
          toast.error('Application record not found.');
          router.push('/dashboard');
          return;
        }

        const data = { id: docSnap.id, ...docSnap.data() } as CollegeRegistration;
        setApp(data);

        // FIX: Only sync from server if we have never initialized the notes state yet
        setAdminNotes((currentNotes) => {
          if (currentNotes === null) {
            return data.review?.requestedChanges || data.review?.reviewerNotes || '';
          }
          return currentNotes;
        });

        setChecklist((currentChecklist) => {
          if (data.review?.checklist && !currentChecklist.repIdentityVerified && !currentChecklist.emailVerified) {
            return {
              repIdentityVerified: !!data.review.checklist.repIdentityVerified,
              emailVerified: !!data.review.checklist.emailVerified || !!data.representative?.emailVerified,
              phoneVerified: !!data.review.checklist.phoneVerified || !!data.representative?.phoneVerified,
              institutionVerified: !!data.review.checklist.institutionVerified,
              locationVerified: !!data.review.checklist.locationVerified,
              documentsVerified: !!data.review.checklist.documentsVerified,
              finalCheckCompleted: !!data.review.checklist.finalCheckCompleted,
            };
          } else if (!data.review?.checklist && !currentChecklist.emailVerified) {
            return {
              ...currentChecklist,
              emailVerified: !!data.representative?.emailVerified,
              phoneVerified: !!data.representative?.phoneVerified,
            };
          }
          return currentChecklist;
        });
      },
      (error) => {
        console.error('Error listening to application:', error);
        toast.error('Failed to stream application data.');
      }
    );

    const logsQuery = query(
      collection(db, 'college_registration_requests', id, 'audit_logs'),
      orderBy('timestamp', 'desc')
    );
    const unsubscribeLogs = onSnapshot(
      logsQuery,
      (snap) => {
        setAuditLogs(
          snap.docs.map((d) => ({
            id: d.id,
            ...d.data(),
          })) as RequestAuditLog[]
        );
      },
      () => {}
    );

    return () => {
      unsubscribeDoc();
      unsubscribeLogs();
    };
  }, [id, router]);

  const formatDate = (timestampVal: any) => {
    if (!timestampVal) return 'N/A';
    try {
      if (typeof timestampVal.toDate === 'function') {
        return timestampVal.toDate().toLocaleString();
      }
      if (typeof timestampVal === 'number') {
        return new Date(timestampVal).toLocaleString();
      }
      return new Date(timestampVal).toLocaleString();
    } catch {
      return 'N/A';
    }
  };

  const formatFileSize = (bytes?: number) => {
    if (!bytes) return '';
    return `${(bytes / 1024).toFixed(1)} KB`;
  };

  const toggleChecklistItem = (key: keyof ReviewChecklist) => {
    if (app?.status === 'approved' || app?.status === 'rejected') return;
    setChecklist((prev) => ({ ...prev, [key]: !prev[key] }));
  };

  const markAllVerified = () => {
    setChecklist({
      repIdentityVerified: true,
      emailVerified: true,
      phoneVerified: true,
      institutionVerified: true,
      locationVerified: true,
      documentsVerified: true,
      finalCheckCompleted: true,
    });
  };

  const isChecklistComplete =
    checklist.repIdentityVerified &&
    checklist.emailVerified &&
    checklist.phoneVerified &&
    checklist.institutionVerified &&
    checklist.locationVerified &&
    checklist.documentsVerified;

  const initiateDecision = (action: 'APPROVE' | 'REJECT' | 'REQUEST_CHANGES') => {
    const currentNotes = adminNotes || '';
    if (action !== 'APPROVE' && currentNotes.trim().length < 5) {
      toast.error('Please enter at least 5 characters of audit notes explaining the rejection or required changes.');
      return;
    }
    if (action === 'APPROVE' && !isChecklistComplete) {
      toast.error('Please complete the verification checklist before provisioning this institution.');
      return;
    }
    setPendingAction(action);
  };

  const executeConfirmedDecision = async () => {
    if (!pendingAction) return;
    const action = pendingAction;
    setPendingAction(null);

    if (action === 'APPROVE') setIsApproving(true);
    if (action === 'REQUEST_CHANGES') setIsRequestingChanges(true);
    if (action === 'REJECT') setIsRejecting(true);

    try {
      const reviewFn = httpsCallable(functions, 'reviewCollegeRegistration');
      await reviewFn({
        applicationId: id,
        action: action,
        notes: (adminNotes || '').trim(),
      });

      toast.success(`Application successfully processed (${action})`);
      router.push('/dashboard');
    } catch (error: any) {
      toast.error(error.message || 'The server rejected this administrative action.');
      setIsApproving(false);
      setIsRequestingChanges(false);
      setIsRejecting(false);
    }
  };

  // ============================================================================
  // CRITICAL FIX: Changed from POST to GET and handled empty JSON responses safely
  // ============================================================================
  const handleViewDocument = async (storagePath: string, docId: string, fileName: string) => {
    if (!storagePath) {
      return toast.error('Document storage path is missing.');
    }

    setViewingDocId(docId);
    try {
      const currentUser = auth.currentUser;
      if (!currentUser) {
        toast.error('Session expired. Please sign in again.');
        return;
      }

      const idToken = await currentUser.getIdToken();

      // Send as a GET request, appending the path safely to the URL parameters
      const response = await fetch(`/api/admin/documents/sign?path=${encodeURIComponent(storagePath)}`, {
        method: 'GET',
        headers: {
          Authorization: `Bearer ${idToken}`,
        },
      });

      // Parse safely to prevent 'Unexpected end of JSON input' on empty error responses
      const text = await response.text();
      const data = text ? JSON.parse(text) : {};

      if (!response.ok) {
        throw new Error(data.error || `Failed to load document preview (Status: ${response.status})`);
      }

      setViewingDocUrl(data.signedUrl);
      setViewingDocName(fileName);
    } catch (error: any) {
      toast.error(error.message || 'An error occurred while loading the document.');
    } finally {
      setViewingDocId(null);
    }
  };
  // ============================================================================

  if (!app) {
    return (
      <div className="flex h-[70vh] items-center justify-center text-slate-500 font-medium">
        <Loader2 className="animate-spin mr-3 text-brand-600" size={28} /> Loading encrypted application payload...
      </div>
    );
  }

  const isTerminal = app.status === 'approved' || app.status === 'rejected';
  const isViewingImage = viewingDocName?.match(/\.(jpeg|jpg|gif|png)$/i) != null;
  const isAnyActionProcessing = isApproving || isRequestingChanges || isRejecting;

  const currentStatusBadgeStyle =
    app.status === 'approved'
      ? 'bg-emerald-50 text-emerald-700 border-emerald-200'
      : app.status === 'rejected'
      ? 'bg-red-50 text-red-700 border-red-200'
      : app.status === 'additional_information_required'
      ? 'bg-purple-50 text-purple-700 border-purple-200'
      : 'bg-amber-50 text-amber-700 border-amber-200';

  const confirmButtonStyle =
    pendingAction === 'APPROVE'
      ? 'bg-emerald-600 hover:bg-emerald-700'
      : pendingAction === 'REQUEST_CHANGES'
      ? 'bg-purple-600 hover:bg-purple-700'
      : 'bg-red-600 hover:bg-red-700';

  return (
    <>
      <div className="mx-auto max-w-6xl space-y-6 pb-24 relative">
        <button
          type="button"
          onClick={() => router.push('/dashboard')}
          className="inline-flex items-center gap-2 text-sm font-bold text-slate-500 hover:text-slate-900 transition-colors"
        >
          <ArrowLeft size={16} /> Return to Application Queue
        </button>

        {/* Top Header */}
        <div className="flex flex-col md:flex-row md:items-end justify-between border-b border-slate-200 pb-6 gap-4 bg-white p-6 rounded-2xl border shadow-2xs">
          <div>
            <div className="flex flex-wrap items-center gap-3 mb-2">
              <h1 className="text-2xl md:text-3xl font-extrabold tracking-tight text-slate-900">
                {app.institution?.name || 'Unnamed Institution'}
              </h1>
              {app.institution?.shortName && (
                <span className="bg-brand-50 text-brand-700 px-3 py-1 rounded-lg text-xs font-extrabold border border-brand-200">
                  {app.institution.shortName}
                </span>
              )}
              <span className="bg-slate-100 text-slate-700 px-2.5 py-1 rounded-lg text-xs font-mono font-semibold border border-slate-200">
                {app.requestId || app.id}
              </span>
            </div>
            <p className="text-xs font-medium text-slate-500">
              Created: {formatDate(app.createdAt)} | Last Updated: {formatDate(app.updatedAt)}
            </p>
          </div>

          <div className="flex items-center gap-2">
            <span className="text-xs font-bold uppercase tracking-wider text-slate-400">Current State:</span>
            <span className={`inline-flex items-center rounded-lg px-3 py-1.5 text-xs font-extrabold uppercase tracking-wider border ${currentStatusBadgeStyle}`}>
              {app.status.replace(/_/g, ' ')}
            </span>
          </div>
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-3 gap-8 pt-2">
          {/* LEFT 2 COLUMNS: Application Sections */}
          <div className="lg:col-span-2 space-y-6">
            <section className="bg-white rounded-2xl border border-slate-200 p-6 shadow-2xs">
              <div className="flex items-center justify-between mb-6">
                <div className="flex items-center gap-3">
                  <div className="bg-blue-50 text-blue-600 p-2.5 rounded-xl border border-blue-100">
                    <User size={20} />
                  </div>
                  <h2 className="text-lg font-bold text-slate-900">1. Representative Identity</h2>
                </div>
                <span className="text-xs font-mono text-slate-400">UID: {app.applicantUid?.slice(0, 10)}...</span>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-6">
                <div>
                  <p className="text-xs font-bold text-slate-400 uppercase tracking-wider mb-1">Full Name</p>
                  <p className="font-bold text-slate-900">{app.representative?.fullName || 'N/A'}</p>
                </div>
                <div>
                  <p className="text-xs font-bold text-slate-400 uppercase tracking-wider mb-1">Official Designation</p>
                  <p className="font-bold text-slate-900">{app.representative?.designation || 'N/A'}</p>
                </div>
                <div>
                  <p className="text-xs font-bold text-slate-400 uppercase tracking-wider mb-1">Official Email</p>
                  <div className="flex items-center gap-2 font-semibold text-slate-900 break-all">
                    {app.representative?.email}
                    {app.representative?.emailVerified ? (
                      <span className="inline-flex items-center gap-1 text-[11px] font-bold bg-emerald-50 text-emerald-700 px-2 py-0.5 rounded border border-emerald-200">
                        <CheckCircle2 size={12} /> OTP Verified
                      </span>
                    ) : (
                      <span className="text-[11px] font-bold bg-amber-50 text-amber-700 px-2 py-0.5 rounded border border-amber-200">
                        Unverified
                      </span>
                    )}
                  </div>
                </div>
                <div>
                  <p className="text-xs font-bold text-slate-400 uppercase tracking-wider mb-1">Office Phone</p>
                  <div className="flex items-center gap-2 font-semibold text-slate-900">
                    {app.representative?.phoneNumber}
                    {app.representative?.phoneVerified ? (
                      <span className="inline-flex items-center gap-1 text-[11px] font-bold bg-emerald-50 text-emerald-700 px-2 py-0.5 rounded border border-emerald-200">
                        <CheckCircle2 size={12} /> SMS Verified
                      </span>
                    ) : (
                      <span className="text-[11px] font-bold bg-amber-50 text-amber-700 px-2 py-0.5 rounded border border-amber-200">
                        Unverified
                      </span>
                    )}
                  </div>
                </div>
              </div>
            </section>

            <section className="bg-white rounded-2xl border border-slate-200 p-6 shadow-2xs">
              <div className="flex items-center gap-3 mb-6">
                <div className="bg-indigo-50 text-indigo-600 p-2.5 rounded-xl border border-indigo-100">
                  <Building size={20} />
                </div>
                <h2 className="text-lg font-bold text-slate-900">2. Institution & Digital Domains</h2>
              </div>

              <div className="space-y-6">
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-6">
                  <div>
                    <p className="text-xs font-bold text-slate-400 uppercase tracking-wider mb-1">Official Email Domain</p>
                    <span className="inline-flex items-center gap-1.5 font-mono text-sm font-bold text-indigo-700 bg-indigo-50 border border-indigo-200 px-3 py-1 rounded-lg">
                      <Globe size={14} /> @{app.institution?.officialDomain || 'N/A'}
                    </span>
                  </div>
                  <div>
                    <p className="text-xs font-bold text-slate-400 uppercase tracking-wider mb-1">Primary Website</p>
                    <a
                      href={app.institution?.website}
                      target="_blank"
                      rel="noreferrer"
                      className="inline-flex items-center gap-1.5 font-bold text-brand-600 hover:underline break-all"
                    >
                      {app.institution?.website} <ExternalLink size={14} />
                    </a>
                  </div>
                </div>

                <div>
                  <p className="text-xs font-bold text-slate-400 uppercase tracking-wider mb-3">
                    Registered Digital Portals ({app.institution?.websites?.length || 0})
                  </p>
                  <div className="space-y-2.5">
                    {app.institution?.websites?.map((site) => (
                      <div
                        key={site.id}
                        className="flex flex-col sm:flex-row sm:justify-between sm:items-center bg-slate-50 px-4 py-3 rounded-xl border border-slate-200/80 gap-2"
                      >
                        <div>
                          <div className="flex items-center gap-2">
                            <span className="text-sm font-bold text-slate-800">{site.type}</span>
                            {site.isPrimary && (
                              <span className="text-[10px] font-bold uppercase bg-brand-50 text-brand-700 border border-brand-200 px-2 py-0.5 rounded">
                                Primary
                              </span>
                            )}
                          </div>
                          {site.description && <p className="text-xs text-slate-500 mt-0.5">{site.description}</p>}
                        </div>
                        <a
                          href={site.url}
                          target="_blank"
                          rel="noreferrer"
                          className="inline-flex items-center gap-1 text-xs font-semibold text-brand-600 hover:underline truncate max-w-xs"
                        >
                          {site.url} <ExternalLink size={12} />
                        </a>
                      </div>
                    ))}
                  </div>
                </div>
              </div>
            </section>

            <section className="bg-white rounded-2xl border border-slate-200 p-6 shadow-2xs">
              <div className="flex items-center gap-3 mb-6">
                <div className="bg-amber-50 text-amber-600 p-2.5 rounded-xl border border-amber-100">
                  <MapPin size={20} />
                </div>
                <h2 className="text-lg font-bold text-slate-900">3. Physical Campus Location</h2>
              </div>

              <p className="text-sm text-slate-900 font-semibold mb-4 p-4 bg-slate-50 rounded-xl border border-slate-200/80">
                {app.location?.formattedAddress || 'No formatted address provided'}
              </p>

              <div className="grid grid-cols-2 sm:grid-cols-4 gap-4 text-sm">
                <div>
                  <span className="text-xs font-bold text-slate-400 uppercase block">City</span>
                  <span className="font-semibold text-slate-900">{app.location?.city || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-xs font-bold text-slate-400 uppercase block">District</span>
                  <span className="font-semibold text-slate-900">{app.location?.district || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-xs font-bold text-slate-400 uppercase block">State</span>
                  <span className="font-semibold text-slate-900">{app.location?.state || 'N/A'}</span>
                </div>
                <div>
                  <span className="text-xs font-bold text-slate-400 uppercase block">Postal Code</span>
                  <span className="font-semibold text-slate-900">{app.location?.postalCode || 'N/A'}</span>
                </div>

                <div className="col-span-2 sm:col-span-4 mt-2 pt-4 border-t border-slate-100 flex flex-wrap items-center justify-between gap-2">
                  <div className="text-xs text-slate-500">
                    Coordinates:{' '}
                    <span className="font-mono font-bold text-slate-800">
                      {app.location?.latitude}, {app.location?.longitude}
                    </span>
                  </div>
                  <a
                    href={`https://www.google.com/maps/search/?api=1&query=${app.location?.latitude},${app.location?.longitude}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-1.5 text-xs font-bold text-brand-600 hover:text-brand-700 bg-brand-50 border border-brand-200 px-3.5 py-2 rounded-xl transition-colors"
                  >
                    Inspect on Google Maps <ExternalLink size={14} />
                  </a>
                </div>
              </div>
            </section>

            <section className="bg-white rounded-2xl border border-slate-200 p-6 shadow-2xs">
              <div className="flex items-center gap-3 mb-6">
                <div className="bg-emerald-50 text-emerald-600 p-2.5 rounded-xl border border-emerald-100">
                  <FileText size={20} />
                </div>
                <h2 className="text-lg font-bold text-slate-900">4. Uploaded Authorization Documents</h2>
              </div>

              <div className="space-y-3">
                {app.documents?.map((docItem) => (
                  <div
                    key={docItem.documentId}
                    className="flex flex-col sm:flex-row sm:justify-between sm:items-center p-4 border border-slate-200 rounded-xl hover:border-slate-300 transition-colors gap-3"
                  >
                    <div>
                      <div className="flex items-center gap-2">
                        <p className="font-bold text-slate-900 text-sm">{docItem.type}</p>
                        {docItem.sizeBytes && (
                          <span className="text-[11px] font-mono text-slate-500 bg-slate-100 px-2 py-0.5 rounded">
                            {formatFileSize(docItem.sizeBytes)}
                          </span>
                        )}
                      </div>
                      <p className="text-xs text-slate-500 mt-0.5 font-mono">{docItem.originalFileName}</p>
                    </div>
                    <button
                      type="button"
                      onClick={() => handleViewDocument(docItem.storagePath, docItem.documentId, docItem.originalFileName)}
                      disabled={viewingDocId === docItem.documentId}
                      className="flex items-center justify-center min-w-[135px] text-xs font-bold text-brand-600 bg-brand-50 hover:bg-brand-600 hover:text-white border border-brand-200 disabled:opacity-50 px-4 py-2.5 rounded-xl transition-all cursor-pointer"
                    >
                      {viewingDocId === docItem.documentId ? (
                        <Loader2 className="animate-spin" size={16} />
                      ) : (
                        'Inspect Document'
                      )}
                    </button>
                  </div>
                ))}
                {(!app.documents || app.documents.length === 0) && (
                  <p className="text-sm text-slate-500 italic py-4">No documents attached to this application.</p>
                )}
              </div>
            </section>

            <section className="bg-white rounded-2xl border border-slate-200 p-6 shadow-2xs">
              <div className="flex items-center gap-3 mb-6">
                <div className="bg-slate-100 text-slate-700 p-2.5 rounded-xl border border-slate-200">
                  <History size={20} />
                </div>
                <h2 className="text-lg font-bold text-slate-900">5. Verification Audit Trail</h2>
              </div>

              {auditLogs.length === 0 ? (
                <p className="text-xs text-slate-400 italic">No audit events logged yet.</p>
              ) : (
                <div className="space-y-3">
                  {auditLogs.map((log) => (
                    <div
                      key={log.id}
                      className="flex flex-col sm:flex-row sm:items-center justify-between p-3.5 rounded-xl bg-slate-50 border border-slate-200/80 text-xs gap-2"
                    >
                      <div>
                        <span className="font-bold uppercase tracking-wider text-slate-800">
                          {log.action.replace(/_/g, ' ')}
                        </span>
                        <span className="text-slate-500 ml-2">
                          ({log.from} → <strong className="text-slate-700">{log.to}</strong>)
                        </span>
                        {log.metadata?.notes && (
                          <p className="text-slate-600 mt-1 bg-white px-2.5 py-1.5 rounded border border-slate-200">
                            Note: {log.metadata.notes}
                          </p>
                        )}
                      </div>
                      <div className="text-right font-mono text-[11px] text-slate-400">
                        <div>{formatDate(log.timestamp)}</div>
                        <div>Actor: {log.performedBy?.slice(0, 8)}...</div>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </section>
          </div>

          {/* RIGHT COLUMN: Sticky Governance Decision & Checklist */}
          <div className="lg:col-span-1">
            <div className="sticky top-6 space-y-6">
              <div className="bg-white rounded-2xl border border-slate-200 p-6 shadow-lg shadow-slate-200/50">
                <div className="flex items-center justify-between mb-4">
                  <h3 className="font-extrabold text-slate-900 flex items-center gap-2">
                    <ShieldAlert className="text-brand-600" size={19} /> Governance Decision
                  </h3>
                  {!isTerminal && (
                    <button
                      type="button"
                      onClick={markAllVerified}
                      className="text-[11px] font-bold text-brand-600 hover:underline flex items-center gap-1"
                    >
                      <Sparkles size={12} /> Check All
                    </button>
                  )}
                </div>

                <div className="mb-6 space-y-2 bg-slate-50 p-3.5 rounded-xl border border-slate-200/80">
                  <p className="text-[11px] font-bold uppercase tracking-wider text-slate-500 mb-2">
                    Mandatory Verification Checklist
                  </p>
                  <ChecklistRow
                    label="1. Representative Identity Verified"
                    checked={checklist.repIdentityVerified}
                    disabled={isTerminal}
                    onClick={() => toggleChecklistItem('repIdentityVerified')}
                  />
                  <ChecklistRow
                    label="2. Official Email OTP Confirmed"
                    checked={checklist.emailVerified}
                    disabled={isTerminal}
                    onClick={() => toggleChecklistItem('emailVerified')}
                  />
                  <ChecklistRow
                    label="3. Office Phone SMS Confirmed"
                    checked={checklist.phoneVerified}
                    disabled={isTerminal}
                    onClick={() => toggleChecklistItem('phoneVerified')}
                  />
                  <ChecklistRow
                    label="4. Domain & Website Match"
                    checked={checklist.institutionVerified}
                    disabled={isTerminal}
                    onClick={() => toggleChecklistItem('institutionVerified')}
                  />
                  <ChecklistRow
                    label="5. Campus Geocode & Address Valid"
                    checked={checklist.locationVerified}
                    disabled={isTerminal}
                    onClick={() => toggleChecklistItem('locationVerified')}
                  />
                  <ChecklistRow
                    label="6. Seal & Authority Docs Authentic"
                    checked={checklist.documentsVerified}
                    disabled={isTerminal}
                    onClick={() => toggleChecklistItem('documentsVerified')}
                  />
                </div>

                {isTerminal ? (
                  <div className="space-y-4">
                    <div
                      className={`p-4 rounded-xl text-sm font-bold border ${
                        app.status === 'approved'
                          ? 'bg-emerald-50 text-emerald-800 border-emerald-200'
                          : 'bg-red-50 text-red-800 border-red-200'
                      }`}
                    >
                      Application was {app.status.toUpperCase()}. Governance editing is locked.
                    </div>
                    <div className="p-4 rounded-xl bg-slate-50 border border-slate-200 space-y-2.5 text-xs text-slate-600">
                      <div>
                        <span className="font-bold text-slate-800">Reviewed At: </span>
                        {formatDate(app.review?.reviewedAt)}
                      </div>
                      <div>
                        <span className="font-bold text-slate-800">Reviewer UID: </span>
                        <span className="font-mono">{app.review?.reviewerUid || 'N/A'}</span>
                      </div>
                      {(app.review?.reviewerNotes || app.review?.rejectionReason || app.review?.requestedChanges) && (
                        <div>
                          <span className="font-bold text-slate-800">Recorded Decision Notes: </span>
                          <p className="mt-1.5 text-slate-700 bg-white p-2.5 rounded-lg border border-slate-200 leading-relaxed">
                            {app.review?.rejectionReason || app.review?.requestedChanges || app.review?.reviewerNotes}
                          </p>
                        </div>
                      )}
                    </div>
                  </div>
                ) : (
                  <div className="space-y-5">
                    <div>
                      <label className="block text-xs font-bold text-slate-600 uppercase tracking-wider mb-2">
                        Reviewer Notes / Rejection or Correction Reason
                      </label>
                      <textarea
                        rows={4}
                        value={adminNotes || ''}
                        onChange={(e) => setAdminNotes(e.target.value)}
                        placeholder="Required if requesting corrections or rejecting. Displayed directly to the college representative in the app..."
                        className="w-full text-sm rounded-xl border border-slate-300 focus:ring-2 focus:ring-brand-500 focus:border-brand-500 p-3 shadow-2xs outline-none"
                      />

                      <div className="mt-2.5">
                        <p className="text-[11px] font-bold text-slate-400 uppercase tracking-wider mb-1.5">
                          Quick-Insert Templates:
                        </p>
                        <div className="flex flex-wrap gap-1.5">
                          {QUICK_NOTE_TEMPLATES.map((tpl, idx) => (
                            <button
                              key={idx}
                              type="button"
                              onClick={() =>
                                setAdminNotes((prev) => ((prev || '').trim() ? `${(prev || '').trim()}\n  ${tpl}` : tpl))
                              }
                              className="text-left text-[11px] bg-slate-100 hover:bg-slate-200 text-slate-700 px-2.5 py-1 rounded-lg border border-slate-200 transition-colors cursor-pointer"
                            >
                              + {tpl.slice(0, 38)}...
                            </button>
                          ))}
                        </div>
                      </div>
                    </div>

                    <div className="space-y-3 pt-4 border-t border-slate-100">
                      <button
                        type="button"
                        onClick={() => initiateDecision('APPROVE')}
                        disabled={isAnyActionProcessing || !isChecklistComplete}
                        title={!isChecklistComplete ? 'Complete all 6 checklist items above to enable approval' : ''}
                        className="w-full flex items-center justify-center gap-2 bg-emerald-600 hover:bg-emerald-700 text-white font-bold py-3.5 px-4 rounded-xl shadow-sm transition-all disabled:opacity-50 cursor-pointer disabled:cursor-not-allowed"
                      >
                        {isApproving ? <Loader2 className="animate-spin" size={18} /> : <CheckCircle2 size={18} />}
                        Approve & Provision Workspace
                      </button>

                      <button
                        type="button"
                        onClick={() => initiateDecision('REQUEST_CHANGES')}
                        disabled={isAnyActionProcessing || (adminNotes || '').trim().length < 5}
                        className="w-full flex items-center justify-center gap-2 bg-purple-100 hover:bg-purple-200 text-purple-800 font-bold py-3.5 px-4 rounded-xl transition-all disabled:opacity-50 cursor-pointer disabled:cursor-not-allowed"
                      >
                        {isRequestingChanges ? <Loader2 className="animate-spin" size={18} /> : <RefreshCcw size={18} />}
                        Request Corrections
                      </button>

                      <button
                        type="button"
                        onClick={() => initiateDecision('REJECT')}
                        disabled={isAnyActionProcessing || (adminNotes || '').trim().length < 5}
                        className="w-full flex items-center justify-center gap-2 bg-white border-2 border-red-200 hover:border-red-300 hover:bg-red-50 text-red-600 font-bold py-3 px-4 rounded-xl transition-all disabled:opacity-50 cursor-pointer disabled:cursor-not-allowed"
                      >
                        {isRejecting ? <Loader2 className="animate-spin" size={18} /> : <XCircle size={18} />}
                        Reject Registration
                      </button>
                    </div>
                  </div>
                )}
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Custom Confirmation Modal */}
      {pendingAction && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/70 backdrop-blur-xs p-4">
          <div className="bg-white w-full max-w-md rounded-2xl border border-slate-200 p-6 shadow-2xl space-y-5">
            <div className="flex items-center justify-between">
              <h3 className="text-lg font-extrabold text-slate-900">
                {pendingAction === 'APPROVE'
                  ? 'Confirm Workspace Provisioning'
                  : pendingAction === 'REQUEST_CHANGES'
                  ? 'Confirm Correction Request'
                  : 'Confirm Application Rejection'}
              </h3>
              <button
                type="button"
                onClick={() => setPendingAction(null)}
                className="p-1 text-slate-400 hover:text-slate-700 rounded-lg"
              >
                <X size={20} />
              </button>
            </div>

            <p className="text-sm text-slate-600 leading-relaxed">
              {pendingAction === 'APPROVE'
                ? `This will immediately provision a live tenant workspace for ${app.institution?.name} (@${app.institution?.officialDomain}) and elevate the representative to a verified College Administrator.`
                : pendingAction === 'REQUEST_CHANGES'
                ? 'This will unlock the application in the Flutter app and notify the representative to address your requested corrections.'
                : `This will reject the application and release the domain reservation (@${app.institution?.officialDomain}) so the institution can start fresh if needed.`}
            </p>

            {(adminNotes || '').trim() && (
              <div className="bg-slate-50 p-3.5 rounded-xl border border-slate-200 text-xs text-slate-700">
                <span className="font-bold block text-slate-900 mb-1">Attached Governance Notes:</span>
                {adminNotes}
              </div>
            )}

            <div className="flex items-center justify-end gap-3 pt-2">
              <button
                type="button"
                onClick={() => setPendingAction(null)}
                className="px-4 py-2.5 rounded-xl text-sm font-bold text-slate-600 hover:bg-slate-100 transition-colors"
              >
                Cancel
              </button>
              <button
                type="button"
                onClick={executeConfirmedDecision}
                className={`px-5 py-2.5 rounded-xl text-sm font-bold text-white shadow-sm transition-colors cursor-pointer ${confirmButtonStyle}`}
              >
                Confirm & Execute
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Secure Document Preview Modal */}
      {viewingDocUrl && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/80 backdrop-blur-xs p-4 md:p-8">
          <div className="bg-white w-full max-w-4xl h-full max-h-[85vh] rounded-2xl shadow-2xl flex flex-col overflow-hidden">
            <div className="flex items-center justify-between px-6 py-4 border-b border-slate-200 bg-slate-50 shrink-0">
              <div className="flex items-center gap-3">
                <div className="bg-brand-100 text-brand-600 p-2 rounded-lg">
                  <FileText size={20} />
                </div>
                <div>
                  <h3 className="font-bold text-slate-900 text-base">{viewingDocName}</h3>
                  <p className="text-xs text-slate-500">Firebase Storage Encrypted Gateway</p>
                </div>
              </div>

              <div className="flex items-center gap-2">
                <a
                  href={viewingDocUrl}
                  download={viewingDocName || 'document.pdf'}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="flex items-center gap-2 px-4 py-2 text-xs font-bold text-white bg-brand-600 hover:bg-brand-500 rounded-xl shadow-sm transition-colors"
                >
                  <Download size={15} /> Download / Open File
                </a>
                <button
                  type="button"
                  onClick={() => {
                    setViewingDocUrl(null);
                    setViewingDocName(null);
                  }}
                  className="p-2 text-slate-500 hover:text-slate-900 hover:bg-slate-200 rounded-xl transition-colors"
                  aria-label="Close viewer"
                >
                  <X size={22} />
                </button>
              </div>
            </div>

            <div className="flex-1 bg-slate-100 relative min-h-0 overflow-auto p-6 flex items-center justify-center">
              {isViewingImage ? (
                <img
                  src={viewingDocUrl}
                  alt={viewingDocName || 'Document Preview'}
                  className="max-w-full max-h-full rounded-xl shadow-md object-contain bg-white p-2 border border-slate-200"
                />
              ) : (
                <div className="text-center space-y-4 max-w-md bg-white p-8 rounded-2xl border border-slate-200 shadow-sm">
                  <div className="mx-auto w-14 h-14 bg-brand-50 text-brand-600 rounded-2xl flex items-center justify-center">
                    <FileText size={28} />
                  </div>
                  <div>
                    <h4 className="font-extrabold text-slate-900 text-lg">{viewingDocName}</h4>
                    <p className="text-xs text-slate-500 mt-1.5 leading-relaxed">
                      For security and compatibility across all mobile and desktop browsers, PDFs are provided via secure signed direct download rather than inline frames.
                    </p>
                  </div>
                  <a
                    href={viewingDocUrl}
                    download={viewingDocName || 'document.pdf'}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center justify-center gap-2 w-full px-5 py-3 text-sm font-bold text-white bg-brand-600 hover:bg-brand-500 rounded-xl shadow-md transition-all"
                  >
                    <Download size={16} /> Open / Download Secure PDF
                  </a>
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </>
  );
}

function ChecklistRow({
  label,
  checked,
  disabled,
  onClick,
}: {
  label: string;
  checked: boolean;
  disabled?: boolean;
  onClick: () => void;
}) {
  const rowStyle = checked
    ? 'text-emerald-800 bg-emerald-50/70'
    : 'text-slate-600 hover:bg-slate-100';
  const cursorStyle = disabled ? 'cursor-default opacity-80' : 'cursor-pointer';

  return (
    <button
      type="button"
      disabled={disabled}
      onClick={onClick}
      className={`w-full flex items-center gap-2.5 text-left py-1.5 px-2 rounded-lg text-xs font-semibold transition-colors ${rowStyle} ${cursorStyle}`}
    >
      {checked ? (
        <CheckSquare size={16} className="text-emerald-600 shrink-0" />
      ) : (
        <Square size={16} className="text-slate-400 shrink-0" />
      )}
      <span className="truncate">{label}</span>
    </button>
  );
}