export type RegistrationStatus =
  | 'draft'
  | 'email_verification_pending'
  | 'email_verified'
  | 'phone_verification_pending'
  | 'phone_verified'
  | 'institution_details'
  | 'location_pending'
  | 'documents_pending'
  | 'ready_for_review'
  | 'submitted'
  | 'under_review'
  | 'additional_information_required'
  | 'resubmitted'
  | 'approved'
  | 'rejected'
  | 'suspended'
  | 'cancelled';

export interface InstitutionWebsite {
  id: string;
  type: string;
  customType?: string;
  url: string;
  description?: string;
  isPrimary: boolean;
  formatValid?: boolean;
  domainConsistency?: string;
  ownershipStatus?: string;
  createdAt?: any;
  updatedAt?: any;
}

export interface ReviewChecklist {
  repIdentityVerified: boolean;
  emailVerified: boolean;
  phoneVerified: boolean;
  institutionVerified: boolean;
  locationVerified: boolean;
  documentsVerified: boolean;
  finalCheckCompleted: boolean;
}

export interface RequestAuditLog {
  id: string;
  action: string;
  from: string;
  to: string;
  performedBy: string;
  metadata?: Record<string, any>;
  timestamp: any;
}

export interface CollegeRegistration {
  id: string;
  requestId: string;
  applicantUid: string;
  status: RegistrationStatus;
  currentStep: number;
  representative: {
    fullName: string;
    designation: string;
    email: string;
    emailVerified: boolean;
    phoneNumber: string;
    phoneVerified: boolean;
  };
  institution: {
    name: string;
    shortName: string;
    website: string;
    officialWebsite?: string;
    officialDomain: string;
    websites: InstitutionWebsite[];
  };
  location: {
    placeId?: string;
    formattedAddress: string;
    addressLine1: string;
    addressLine2?: string;
    city: string;
    district?: string;
    state: string;
    country?: string;
    postalCode: string;
    latitude: number;
    longitude: number;
    isConfirmed?: boolean;
  };
  documents: {
    documentId: string;
    type: string;
    originalFileName: string;
    storagePath: string;
    contentType?: string;
    sizeBytes?: number;
    uploadedAt?: any;
    uploadedBy?: string;
    status: string;
  }[];
  verification?: {
    email?: { verified: boolean; verifiedAt?: any };
    phone?: { verified: boolean; verifiedAt?: any };
  };
  review: {
    submittedAt?: any;
    reviewedAt?: any;
    reviewerUid?: string;
    reviewerNotes?: string;
    rejectionCategory?: string;
    rejectionReason?: string;
    requestedChanges?: string;
    checklist?: ReviewChecklist;
  };
  createdAt: any;
  updatedAt: any;
}