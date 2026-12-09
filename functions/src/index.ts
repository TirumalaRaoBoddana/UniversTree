import * as admin from 'firebase-admin';
import * as crypto from 'crypto';
import * as nodemailer from 'nodemailer';
import { onCall, HttpsError, CallableRequest } from 'firebase-functions/v2/https';
import { getFirestore, FieldValue, Transaction } from 'firebase-admin/firestore';

// Initialize Firebase Admin just once
if (!admin.apps.length) {
    admin.initializeApp();
}

const db = getFirestore();

// Helper to hash tokens or OTPs
function hashToken(val: string): string {
    return crypto.createHash("sha256").update(val).digest("hex");
}

function getTransporter() {
    const smtpEmail = process.env.SMTP_FROM_EMAIL;
    const smtpPassword = process.env.SMTP_PASSWORD;

    if (!smtpEmail || !smtpPassword) {
        console.error("Missing SMTP credentials in .env file.");
        throw new HttpsError("internal", "Email server configuration is missing on the backend.");
    }

    return nodemailer.createTransport({
        service: "gmail",
        auth: { user: smtpEmail, pass: smtpPassword },
    });
}

// ============================================================================
// 1. EMAIL VERIFICATION & OTP LOGIC
// ============================================================================

export const sendVerificationEmail = onCall(async (request) => {
    const email = (request.data.email || "").trim().toLowerCase();
    if (!email || !email.includes("@")) {
        throw new HttpsError("invalid-argument", "Valid email address is required.");
    }

    const now = Date.now();
    const otpRef = db.collection("email_otps").doc(email);
    const otpDoc = await otpRef.get();

    if (otpDoc.exists) {
        const existing = otpDoc.data();
        if (existing && existing.createdAt && now - existing.createdAt < 60000) {
            const waitSeconds = Math.ceil((60000 - (now - existing.createdAt)) / 1000);
            throw new HttpsError("resource-exhausted", `Please wait ${waitSeconds} seconds before requesting another code.`);
        }
    }

    const otp = crypto.randomInt(100000, 999999).toString();
    const hashedOtp = hashToken(`${email}:${otp}`);

    await otpRef.set({
        hashedOtp,
        createdAt: now,
        expiresAt: now + (10 * 60 * 1000), // 10 minutes
        attempts: 0,
    });

    const smtpEmail = process.env.SMTP_FROM_EMAIL;
    const transporter = getTransporter();

    const htmlContent = `
        <div style='font-family: Arial, sans-serif; padding: 24px; color: #172033; max-width: 560px; margin: 0 auto; border: 1px solid #e2e8f0; border-radius: 12px;'>
          <h2 style='color: #0f172a; margin-top: 0;'>Email Verification</h2>
          <p>You are registering an institution on Universtree.</p>
          <p>Your official 6-digit verification code is:</p>
          <div style='background-color: #f1f5f9; padding: 18px; border-radius: 8px; text-align: center; margin: 24px 0;'>
            <span style='font-size: 32px; font-weight: bold; letter-spacing: 8px; color: #2563eb;'>${otp}</span>
          </div>
          <p style='font-size: 13px; color: #64748b;'>This code expires in 10 minutes. For security reasons, please do not share this code with anyone.</p>
        </div>`;

    try {
        await transporter.sendMail({
            from: `"Universtree Verification" <${smtpEmail}>`,
            to: email,
            subject: "Universtree: Verify your Institution Email",
            html: htmlContent,
        });
        return { success: true };
    } catch (error) {
        console.error("SMTP error:", error);
        throw new HttpsError("internal", "Failed to dispatch email. Please try again later.");
    }
});

export const verifyEmailOtp = onCall(async (request) => {
    const email = (request.data.email || "").trim().toLowerCase();
    const code = (request.data.code || "").trim();

    if (!email || code.length !== 6) {
        throw new HttpsError("invalid-argument", "Email and valid 6-digit code are required.");
    }

    const otpRef = db.collection("email_otps").doc(email);
    const otpDoc = await otpRef.get();

    if (!otpDoc.exists) {
        throw new HttpsError("not-found", "No verification code found. Please request a new code.");
    }

    const otpData = otpDoc.data()!;
    const now = Date.now();

    if (now > otpData.expiresAt) {
        await otpRef.delete();
        throw new HttpsError("deadline-exceeded", "The verification code has expired. Please request a new one.");
    }

    if (otpData.attempts >= 5) {
        await otpRef.delete();
        throw new HttpsError("permission-denied", "Too many failed attempts. Please request a new verification code.");
    }

    if (hashToken(`${email}:${code}`) !== otpData.hashedOtp) {
        await otpRef.update({ attempts: FieldValue.increment(1) });
        return { verified: false };
    }

    await otpRef.delete();
    return { verified: true };
});

// ============================================================================
// 2. COLLEGE REGISTRATION REVIEW & ACTIVATION INVITATIONS
// ============================================================================

const verifyAdmin = (request: CallableRequest) => {
    if (!request.auth) {
        throw new HttpsError('unauthenticated', 'Security Error: User must be logged in.');
    }
    if (request.auth.token.platformAdmin !== true && request.auth.token.role !== 'super_admin' && request.auth.token.role !== 'platform_admin') {
        throw new HttpsError('permission-denied', 'Security Error: Requires platform administrator privileges.');
    }
};

const deriveShortName = (fullName: string, domain: string): string => {
    const stopWords = new Set(['of', 'and', 'the', 'for', 'in', 'at', 'to', 'a', 'an']);
    const words = (fullName || '').replace(/[^a-zA-Z\s]/g, ' ').trim().split(/\s+/).filter((w) => w.length > 0 && !stopWords.has(w.toLowerCase()));
    if (words.length >= 2) return words.slice(0, 6).map((w) => w[0].toUpperCase()).join('');
    if (words.length === 1 && words[0].length >= 2) return words[0].substring(0, Math.min(4, words[0].length)).toUpperCase();
    if (domain) return domain.split('.')[0].toUpperCase();
    return 'CAMPUS';
};

export const reviewCollegeRegistration = onCall(async (request) => {
    verifyAdmin(request);
    const { applicationId, action, notes } = request.data || {};

    if (!applicationId || typeof applicationId !== 'string') throw new HttpsError('invalid-argument', 'Valid applicationId is required.');
    if (!['APPROVE', 'REJECT', 'REQUEST_CHANGES'].includes(action)) throw new HttpsError('invalid-argument', 'Invalid action.');

    const trimmedNotes = typeof notes === 'string' ? notes.trim() : '';
    if (action !== 'APPROVE' && trimmedNotes.length < 5) {
        throw new HttpsError('invalid-argument', 'A detailed reason/notes field (min 5 characters) is required.');
    }

    const regRef = db.collection('college_registration_requests').doc(applicationId);
    const globalAuditRef = db.collection('admin_audit_logs').doc();
    const requestAuditRef = regRef.collection('audit_logs').doc();

    try {
        let rawToken = '';
        let invitationId = '';
        let representativeEmail = '';
        let institutionName = '';

        await db.runTransaction(async (transaction: Transaction) => {
            const doc = await transaction.get(regRef);
            if (!doc.exists) throw new HttpsError('not-found', 'Application not found.');

            const data = doc.data() || {};
            if (data.status === 'approved' || data.status === 'rejected') {
                throw new HttpsError('failed-precondition', `Application is already finalized (${data.status}).`);
            }

            const institution = data.institution || {};
            const representative = data.representative || {};
            const location = data.location || {};
            const existingReview = data.review || {};

            representativeEmail = (representative.email || '').trim().toLowerCase();
            institutionName = institution.name || 'Campus College';

            const rawDomain = (institution.officialDomain || '').trim().toLowerCase();
            const domainRef = rawDomain ? db.collection('registered_domains').doc(rawDomain) : null;
            const domainSnap = domainRef ? await transaction.get(domainRef) : null;

            let newStatus = 'under_review';
            if (action === 'APPROVE') newStatus = 'approved';
            else if (action === 'REJECT') newStatus = 'rejected';
            else if (action === 'REQUEST_CHANGES') newStatus = 'additional_information_required';

            const isApproved = action === 'APPROVE';

            const updatePayload: Record<string, any> = {
                status: newStatus,
                updatedAt: FieldValue.serverTimestamp(),
                review: {
                    submittedAt: existingReview.submittedAt || data.createdAt || FieldValue.serverTimestamp(),
                    reviewedAt: FieldValue.serverTimestamp(),
                    reviewerUid: request.auth?.uid || null,
                    reviewerNotes: trimmedNotes || existingReview.reviewerNotes || null,
                    rejectionCategory: action === 'REJECT' ? (existingReview.rejectionCategory || 'governance_review') : null,
                    rejectionReason: action === 'REJECT' ? trimmedNotes : null,
                    requestedChanges: action === 'REQUEST_CHANGES' ? trimmedNotes : null,
                    checklist: {
                        repIdentityVerified: isApproved,
                        emailVerified: true,
                        phoneVerified: true,
                        institutionVerified: isApproved,
                        locationVerified: isApproved,
                        documentsVerified: isApproved,
                        finalCheckCompleted: isApproved,
                    },
                },
            };

            if (action === 'REQUEST_CHANGES') updatePayload.currentStep = 7;
            transaction.update(regRef, updatePayload);

            const adminUid = request.auth?.uid || 'system_admin';
            const adminEmail = request.auth?.token?.email || 'admin@universtree.app';

            transaction.set(globalAuditRef, {
                adminUid, adminEmail,
                action: `APPLICATION_${action}`,
                targetRegistrationId: applicationId,
                previousStatus: data.status || 'unknown',
                newStatus,
                reason: trimmedNotes || null,
                timestamp: FieldValue.serverTimestamp(),
            });

            transaction.set(requestAuditRef, {
                action: `application_${newStatus}`,
                from: data.status || 'unknown',
                to: newStatus,
                performedBy: adminUid,
                metadata: { adminEmail, notes: trimmedNotes || null },
                timestamp: FieldValue.serverTimestamp(),
            });

            if (action === 'REJECT' && domainRef && domainSnap && domainSnap.exists) {
                const reservedRequestId = domainSnap.data()?.requestId;
                if (!reservedRequestId || reservedRequestId === applicationId) transaction.delete(domainRef);
            }

            if (action === 'APPROVE') {
                const applicantUid = data.applicantUid;
                const domain = rawDomain || 'unknown.edu';
                const collegeId = domain.replace(/\./g, '_');
                const shortName = (institution.shortName || '').trim() || deriveShortName(institution.name || '', domain);

                if (domainRef) {
                    transaction.set(domainRef, {
                        requestId: applicationId,
                        collegeId,
                        reservedBy: applicantUid || adminUid,
                        status: 'approved',
                        approvedAt: FieldValue.serverTimestamp(),
                    }, { merge: true });
                }

                transaction.set(db.collection('colleges').doc(collegeId), {
                    id: collegeId,
                    university_id: 'universtree_univ',
                    name: institutionName,
                    short_name: shortName,
                    domain,
                    website: institution.website || '',
                    websites: institution.websites || [],
                    campus_location: location.formattedAddress || `${location.city || ''}, ${location.state || ''}`.trim(),
                    location,
                    departments: [],
                    status: 'SETUP_IN_PROGRESS',
                    setup_completed: false,
                    approved_at: FieldValue.serverTimestamp(),
                    approved_by: adminUid,
                }, { merge: true });

                if (applicantUid && typeof applicantUid === 'string') {
                    transaction.set(db.collection('users').doc(applicantUid), {
                        uid: applicantUid,
                        email: representativeEmail,
                        display_name: representative.fullName || 'College Administrator',
                        role: 'college_admin',
                        college_id: collegeId,
                        tenant_id: collegeId,
                        university_id: 'universtree_univ',
                        department: 'Administration',
                        branch: representative.designation || 'Admin',
                        academic_year: 0,
                        verification_status: 'verified',
                        registration_id: applicationId,
                        profile_completed: true,
                        updated_at: FieldValue.serverTimestamp(),
                    }, { merge: true });
                }

                // Generate Single-Use Activation Invitation Token
                rawToken = crypto.randomBytes(32).toString('hex');
                const hashedToken = hashToken(rawToken);
                invitationId = db.collection('institution_invitations').doc().id;

                const expiresAt = new Date();
                expiresAt.setDate(expiresAt.getDate() + 7); // 7-day expiration

                transaction.set(db.collection('institution_invitations').doc(invitationId), {
                    id: invitationId,
                    institution_id: collegeId,
                    email: representativeEmail,
                    role: 'college_admin',
                    hashed_token: hashedToken,
                    status: 'pending',
                    created_at: FieldValue.serverTimestamp(),
                    expires_at: admin.firestore.Timestamp.fromDate(expiresAt),
                });
            }
        });

        // Dispatch approval email with activation token if approved
        if (action === 'APPROVE' && representativeEmail && rawToken) {
            try {
                const smtpEmail = process.env.SMTP_FROM_EMAIL;
                const transporter = getTransporter();
                const activationUrl = `https://universtree-3d91e.web.app/auth/activate?invitationId=${invitationId}&token=${rawToken}`;

                await transporter.sendMail({
                    from: `"Universtree Approval" <${smtpEmail}>`,
                    to: representativeEmail,
                    subject: `Universtree: ${institutionName} Registration Approved!`,
                    html: `
                      <div style='font-family: Arial, sans-serif; padding: 24px; color: #172033; max-width: 600px; margin: 0 auto; border: 1px solid #e2e8f0; border-radius: 12px;'>
                        <h2 style='color: #001F3F;'>Congratulations! Your Institution is Approved</h2>
                        <p>We are pleased to inform you that the application for <strong>${institutionName}</strong> on Universtree has been reviewed and approved by Platform Governance.</p>
                        <p>To activate your College Administrator account and proceed with setting up your campus hierarchy, please click the button below:</p>
                        <div style='text-align: center; margin: 30px 0;'>
                          <a href='${activationUrl}' style='background-color: #001F3F; color: #ffffff; padding: 14px 28px; border-radius: 8px; text-decoration: none; font-weight: bold; display: inline-block;'>Activate College Administrator Account</a>
                        </div>
                        <p style='font-size: 13px; color: #64748b;'>Note: Universtree is an Android App. Opening this link on your Android phone will launch the app, or you can download the APK from the webpage.</p>
                      </div>`,
                });
            } catch (mailErr) {
                console.error('Failed to send activation email:', mailErr);
            }
        }

        return { success: true, status: action, message: `Application successfully processed (${action}).` };
    } catch (error: any) {
        if (error instanceof HttpsError) throw error;
        throw new HttpsError('internal', error?.message || 'Transaction failed.');
    }
});

// ============================================================================
// 3. COLLEGE ADMIN ACTIVATION (CONSUMING INVITATION TOKEN)
// ============================================================================

export const acceptInstitutionInvitation = onCall(async (request) => {
    const { invitationId, token, password } = request.data || {};

    if (!invitationId || !token) {
        throw new HttpsError('invalid-argument', 'Valid invitation ID and token are required.');
    }

    const hashedToken = hashToken(token);
    const invRef = db.collection('institution_invitations').doc(invitationId);

    try {
        await db.runTransaction(async (transaction) => {
            const invSnap = await transaction.get(invRef);
            if (!invSnap.exists) throw new HttpsError('not-found', 'Invitation not found or invalid.');

            const invData = invSnap.data()!;
            if (invData.status !== 'pending') {
                throw new HttpsError('failed-precondition', 'This activation invitation has already been consumed or revoked.');
            }

            if (invData.hashed_token !== hashedToken) {
                throw new HttpsError('permission-denied', 'Invalid activation token.');
            }

            if (invData.expires_at && invData.expires_at.toDate() < new Date()) {
                transaction.update(invRef, { status: 'expired' });
                throw new HttpsError('deadline-exceeded', 'This activation link has expired.');
            }

            const email = invData.email;
            const collegeId = invData.institution_id;

            // Get or update Firebase Auth user
            let userRecord;
            try {
                userRecord = await admin.auth().getUserByEmail(email);
                if (password && password.length >= 8) {
                    await admin.auth().updateUser(userRecord.uid, { password, emailVerified: true });
                } else {
                    await admin.auth().updateUser(userRecord.uid, { emailVerified: true });
                }
            } catch (_) {
                userRecord = await admin.auth().createUser({
                    email,
                    password: password && password.length >= 8 ? password : crypto.randomBytes(12).toString('hex'),
                    emailVerified: true,
                });
            }

            const uid = userRecord.uid;

            // Mint Custom Claims
            await admin.auth().setCustomUserClaims(uid, {
                role: 'college_admin',
                institutionRole: 'college_admin',
                tenantId: collegeId,
                institutionId: collegeId,
            });

            // Update user profile in Firestore
            transaction.set(db.collection('users').doc(uid), {
                uid,
                email,
                role: 'college_admin',
                college_id: collegeId,
                tenant_id: collegeId,
                verification_status: 'verified',
                updated_at: FieldValue.serverTimestamp(),
            }, { merge: true });

            // Mark invitation consumed
            transaction.update(invRef, {
                status: 'consumed',
                consumed_at: FieldValue.serverTimestamp(),
                consumed_by_uid: uid,
            });
        });

        return { success: true, message: 'Account successfully activated.' };
    } catch (error: any) {
        if (error instanceof HttpsError) throw error;
        throw new HttpsError('internal', error?.message || 'Activation failed.');
    }
});

// ============================================================================
// 4. HIERARCHY MANAGEMENT: COURSES, DEPARTMENTS, SECTIONS
// ============================================================================

const verifyCollegeAdmin = async (request: CallableRequest, collegeId: string) => {
    if (!request.auth) {
        throw new HttpsError('unauthenticated', 'User must be authenticated.');
    }
    const uid = request.auth.uid;
    const token = request.auth.token;

    // 1. Check custom claims
    if (token.platformAdmin === true || token.role === 'super_admin' || token.role === 'platform_admin') return;

    if (token.tenantId === collegeId || token.institutionId === collegeId || token.college_id === collegeId) {
        return;
    }

    // 2. Fallback check against Firestore /users/{uid} or /colleges/{collegeId} or /college_registration_requests
    try {
        const userDoc = await db.collection('users').doc(uid).get();
        if (userDoc.exists) {
            const userData = userDoc.data() || {};
            const userCollegeId = userData.college_id || userData.tenant_id;
            const userRole = userData.role;

            if (userRole === 'college_admin' && (userCollegeId === collegeId || !userCollegeId)) {
                return;
            }
            if (userRole === 'platform_admin' || userRole === 'super_admin') {
                return;
            }
        }

        // Also check if user is the applicantUid on approved/submitted college_registration_requests for this collegeId
        const regSnap = await db.collection('college_registration_requests').where('applicantUid', '==', uid).limit(1).get();
        if (!regSnap.empty) {
            const regData = regSnap.docs[0].data();
            const domain = (regData.institution?.officialDomain || '').trim().toLowerCase().replace(/\./g, '_');
            if (domain === collegeId || regData.status === 'approved') {
                return;
            }
        }
    } catch (_) {}

    throw new HttpsError('permission-denied', 'Access Denied: You are not authorized for this institution.');
};

export const createCourse = onCall(async (request) => {
    const { institutionId, name, code, description, type } = request.data || {};
    if (!institutionId || !name || !code) {
        throw new HttpsError('invalid-argument', 'Institution ID, course name, and code are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const courseRef = db.collection('colleges').doc(institutionId).collection('courses').doc();
    await courseRef.set({
        id: courseRef.id,
        institution_id: institutionId,
        name: name.trim(),
        code: code.trim().toUpperCase(),
        description: description || '',
        type: type || 'Independent',
        status: 'active',
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
    });

    return { success: true, courseId: courseRef.id };
});

export const createDepartment = onCall(async (request) => {
    const { institutionId, courseId, stageId, name, code, description, unitType } = request.data || {};
    if (!institutionId || !courseId || !name || !code) {
        throw new HttpsError('invalid-argument', 'Institution ID, Course ID, department name, and code are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const deptRef = db.collection('colleges').doc(institutionId).collection('departments').doc();
    await deptRef.set({
        id: deptRef.id,
        institution_id: institutionId,
        course_id: courseId,
        stage_id: stageId || '',
        name: name.trim(),
        code: code.trim().toUpperCase(),
        description: description || '',
        unit_type: unitType || 'Department',
        status: 'active',
        hod_faculty_id: null,
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
    });

    return { success: true, departmentId: deptRef.id };
});

export const createSection = onCall(async (request) => {
    const { institutionId, courseId, stageId, departmentId, name, code, academicYear, semester } = request.data || {};
    if (!institutionId || !courseId || !departmentId || !name || !code || !academicYear) {
        throw new HttpsError('invalid-argument', 'Institution ID, Course ID, Department ID, name, code, and academic year are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const sectionRef = db.collection('colleges').doc(institutionId).collection('sections').doc();
    await sectionRef.set({
        id: sectionRef.id,
        institution_id: institutionId,
        course_id: courseId,
        stage_id: stageId || '',
        department_id: departmentId,
        name: name.trim(),
        code: code.trim().toUpperCase(),
        academic_year: academicYear,
        semester: semester || '1',
        status: 'active',
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
    });

    return { success: true, sectionId: sectionRef.id };
});

// ============================================================================
// 5. HOD APPOINTMENT, FACULTY INVITATION & HOD REPLACEMENT
// ============================================================================

async function doInviteHod(
    institutionId: string,
    courseId: string,
    departmentId: string,
    fullName: string,
    email: string,
    designation: string,
    employmentType?: string,
    specializations?: string[],
    callerUid?: string
) {
    const cleanEmail = email.trim().toLowerCase();
    const deptRef = db.collection('colleges').doc(institutionId).collection('departments').doc(departmentId);

    let invitationId = '';
    let rawToken = '';

    await db.runTransaction(async (transaction) => {
        const deptSnap = await transaction.get(deptRef);
        if (!deptSnap.exists) throw new HttpsError('not-found', 'Department not found.');

        const deptData = deptSnap.data()!;
        if (deptData.hod_faculty_id) {
            throw new HttpsError('failed-precondition', 'An active HOD is already appointed for this department. Replace the HOD first.');
        }

        rawToken = crypto.randomBytes(32).toString('hex');
        const hashedToken = hashToken(rawToken);
        const invRef = db.collection('colleges').doc(institutionId).collection('faculty_invitations').doc();
        invitationId = invRef.id;

        const expiresAt = new Date();
        expiresAt.setDate(expiresAt.getDate() + 7);

        transaction.set(invRef, {
            id: invitationId,
            institution_id: institutionId,
            course_id: courseId,
            stage_id: deptData.stage_id || '',
            department_id: departmentId,
            full_name: fullName.trim(),
            email: cleanEmail,
            designation,
            employment_type: employmentType || 'full_time',
            specializations: specializations || [],
            role: 'hod',
            hashed_token: hashedToken,
            status: 'pending',
            invited_by_uid: callerUid || 'admin',
            created_at: FieldValue.serverTimestamp(),
            expires_at: admin.firestore.Timestamp.fromDate(expiresAt),
        });
    });

    // Send HOD invitation email
    try {
        const smtpEmail = process.env.SMTP_FROM_EMAIL;
        const transporter = getTransporter();
        const activationUrl = `https://universtree-3d91e.web.app/auth/activate-faculty?invitationId=${invitationId}&token=${rawToken}`;

        await transporter.sendMail({
            from: `"Universtree Onboarding" <${smtpEmail}>`,
            to: cleanEmail,
            subject: 'Universtree: Head of Department (HOD) Appointment Invitation',
            html: `
              <div style='font-family: Arial, sans-serif; padding: 24px; color: #172033; max-width: 600px; margin: 0 auto; border: 1px solid #e2e8f0; border-radius: 12px;'>
                <h2 style='color: #001F3F;'>Appointment as Head of Department</h2>
                <p>Dear <strong>${fullName}</strong>,</p>
                <p>You have been officially invited to serve as Head of Department (HOD) on Universtree.</p>
                <div style='text-align: center; margin: 30px 0;'>
                  <a href='${activationUrl}' style='background-color: #001F3F; color: #ffffff; padding: 14px 28px; border-radius: 8px; text-decoration: none; font-weight: bold; display: inline-block;'>Accept HOD Appointment</a>
                </div>
              </div>`,
        });
    } catch (mailErr) {
        console.error('Failed to send HOD invitation email:', mailErr);
    }

    return { success: true, invitationId };
}

export const inviteHod = onCall(async (request) => {
    const { institutionId, courseId, departmentId, fullName, email, designation, employmentType, specializations } = request.data || {};
    if (!institutionId || !courseId || !departmentId || !fullName || !email || !designation) {
        throw new HttpsError('invalid-argument', 'Institution ID, Course ID, Department ID, Full Name, Email, and Designation are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    return await doInviteHod(
        institutionId,
        courseId,
        departmentId,
        fullName,
        email,
        designation,
        employmentType,
        specializations,
        request.auth?.uid
    );
});

export const replaceDepartmentHod = onCall(async (request) => {
    const { institutionId, departmentId, newHodEmail, newHodName, newHodDesignation, newHodEmploymentType, specializations } = request.data || {};
    if (!institutionId || !departmentId || !newHodEmail || !newHodName || !newHodDesignation) {
        throw new HttpsError('invalid-argument', 'Institution ID, Department ID, and new HOD details are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const deptRef = db.collection('colleges').doc(institutionId).collection('departments').doc(departmentId);
    let courseId = '';

    await db.runTransaction(async (transaction) => {
        const deptSnap = await transaction.get(deptRef);
        if (!deptSnap.exists) throw new HttpsError('not-found', 'Department not found.');

        const deptData = deptSnap.data()!;
        courseId = deptData.course_id || '';
        const oldHodFacultyId = deptData.hod_faculty_id;

        if (oldHodFacultyId) {
            // Revoke active HOD appointment record
            const appts = await db.collection('colleges').doc(institutionId).collection('hod_appointments')
                .where('department_id', '==', departmentId)
                .where('status', '==', 'active')
                .get();

            appts.forEach((doc) => {
                transaction.update(doc.ref, {
                    status: 'revoked',
                    revoked_at: FieldValue.serverTimestamp(),
                });
            });

            // Update old HOD's faculty profile role back to "faculty" while keeping profile active!
            const oldFacultyRef = db.collection('colleges').doc(institutionId).collection('faculty_profiles').doc(oldHodFacultyId);
            transaction.update(oldFacultyRef, { role: 'faculty', updated_at: FieldValue.serverTimestamp() });
        }

        // Clear active HOD on department
        transaction.update(deptRef, { hod_faculty_id: null, updated_at: FieldValue.serverTimestamp() });
    });

    // Invite the new HOD
    return await doInviteHod(
        institutionId,
        courseId,
        departmentId,
        newHodName,
        newHodEmail,
        newHodDesignation,
        newHodEmploymentType,
        specializations,
        request.auth?.uid
    );
});

export const acceptFacultyInvitation = onCall(async (request) => {
    const { invitationId, token, password } = request.data || {};
    if (!invitationId || !token) {
        throw new HttpsError('invalid-argument', 'Valid invitation ID and token are required.');
    }

    const hashedToken = hashToken(token);

    let userEmail = '';
    let userRole = 'faculty';

    // Find invitation across colleges
    const invSnap = await db.collectionGroup('faculty_invitations')
        .where('id', '==', invitationId)
        .where('status', '==', 'pending')
        .limit(1)
        .get();

    if (invSnap.empty) throw new HttpsError('not-found', 'Faculty invitation not found or expired.');

    const invDoc = invSnap.docs[0];
    const invData = invDoc.data();

    if (invData.hashed_token !== hashedToken) throw new HttpsError('permission-denied', 'Invalid token.');

    const institutionId = invData.institution_id;
    const courseId = invData.course_id;
    const departmentId = invData.department_id;
    userEmail = invData.email;
    userRole = invData.role || 'faculty';

    // Get or create Auth user
    let userRecord;
    try {
        userRecord = await admin.auth().getUserByEmail(userEmail);
        if (password && password.length >= 8) {
            await admin.auth().updateUser(userRecord.uid, { password, emailVerified: true });
        } else {
            await admin.auth().updateUser(userRecord.uid, { emailVerified: true });
        }
    } catch (_) {
        userRecord = await admin.auth().createUser({
            email: userEmail,
            password: password && password.length >= 8 ? password : crypto.randomBytes(12).toString('hex'),
            emailVerified: true,
            displayName: invData.full_name,
        });
    }

    const uid = userRecord.uid;

    // Mint Custom Claims
    await admin.auth().setCustomUserClaims(uid, {
        role: userRole,
        institutionRole: userRole,
        institutionId,
        tenantId: institutionId,
        departmentId,
    });

    const batch = db.batch();

    // Mark invitation consumed
    batch.update(invDoc.ref, { status: 'consumed', consumed_at: FieldValue.serverTimestamp(), consumed_by_uid: uid });

    // Update global user document
    batch.set(db.collection('users').doc(uid), {
        uid,
        email: userEmail,
        display_name: invData.full_name,
        role: userRole,
        college_id: institutionId,
        tenant_id: institutionId,
        department: departmentId,
        verification_status: 'verified',
        updated_at: FieldValue.serverTimestamp(),
    }, { merge: true });

    // Create Faculty Profile
    const profileRef = db.collection('colleges').doc(institutionId).collection('faculty_profiles').doc(uid);
    batch.set(profileRef, {
        user_id: uid,
        institution_id: institutionId,
        course_id: courseId,
        department_id: departmentId,
        full_name: invData.full_name,
        official_email: userEmail,
        role: userRole,
        designation: invData.designation || 'Assistant Professor',
        employment_type: invData.employment_type || 'full_time',
        specializations: invData.specializations || [],
        status: 'active',
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
    }, { merge: true });

    // If HOD, create active HOD appointment & link department
    if (userRole === 'hod') {
        const apptRef = db.collection('colleges').doc(institutionId).collection('hod_appointments').doc();
        batch.set(apptRef, {
            id: apptRef.id,
            institution_id: institutionId,
            course_id: courseId,
            department_id: departmentId,
            faculty_id: uid,
            status: 'active',
            appointed_by_uid: invData.invited_by_uid || 'admin',
            appointed_at: FieldValue.serverTimestamp(),
        });

        const deptRef = db.collection('colleges').doc(institutionId).collection('departments').doc(departmentId);
        batch.update(deptRef, { hod_faculty_id: uid, updated_at: FieldValue.serverTimestamp() });
    }

    await batch.commit();

    return { success: true, message: 'Faculty profile activated successfully.' };
});

export const inviteFaculty = onCall(async (request) => {
    const { institutionId, courseId, departmentId, fullName, email, designation, employmentType, specializations } = request.data || {};
    if (!institutionId || !departmentId || !fullName || !email || !designation) {
        throw new HttpsError('invalid-argument', 'Institution ID, Department ID, Full Name, Email, and Designation are required.');
    }

    // Verify calling user is College Admin OR current active HOD of that department
    if (!request.auth) throw new HttpsError('unauthenticated', 'User must be authenticated.');
    const callerUid = request.auth.uid;
    const token = request.auth.token;

    let isAuthorized = token.platformAdmin === true || token.role === 'super_admin' || token.tenantId === institutionId;
    if (!isAuthorized) {
        // Check if caller is active HOD for this department
        const deptSnap = await db.collection('colleges').doc(institutionId).collection('departments').doc(departmentId).get();
        if (deptSnap.exists && deptSnap.data()?.hod_faculty_id === callerUid) {
            isAuthorized = true;
        }
    }

    if (!isAuthorized) throw new HttpsError('permission-denied', 'Access Denied: You can only invite faculty for your authorized department.');

    const cleanEmail = email.trim().toLowerCase();
    const invRef = db.collection('colleges').doc(institutionId).collection('faculty_invitations').doc();
    const rawToken = crypto.randomBytes(32).toString('hex');
    const hashedToken = hashToken(rawToken);

    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + 7);

    await invRef.set({
        id: invRef.id,
        institution_id: institutionId,
        course_id: courseId || '',
        department_id: departmentId,
        full_name: fullName.trim(),
        email: cleanEmail,
        designation,
        employment_type: employmentType || 'full_time',
        specializations: specializations || [],
        role: 'faculty',
        hashed_token: hashedToken,
        status: 'pending',
        invited_by_uid: callerUid,
        created_at: FieldValue.serverTimestamp(),
        expires_at: admin.firestore.Timestamp.fromDate(expiresAt),
    });

    // Send Faculty invitation email
    try {
        const smtpEmail = process.env.SMTP_FROM_EMAIL;
        const transporter = getTransporter();
        const activationUrl = `https://universtree-3d91e.web.app/auth/activate-faculty?invitationId=${invRef.id}&token=${rawToken}`;

        await transporter.sendMail({
            from: `"Universtree Onboarding" <${smtpEmail}>`,
            to: cleanEmail,
            subject: 'Universtree: Faculty Appointment Invitation',
            html: `
              <div style='font-family: Arial, sans-serif; padding: 24px; color: #172033; max-width: 600px; margin: 0 auto; border: 1px solid #e2e8f0; border-radius: 12px;'>
                <h2 style='color: #001F3F;'>Faculty Invitation</h2>
                <p>Dear <strong>${fullName}</strong>,</p>
                <p>You have been invited to join the faculty on Universtree.</p>
                <div style='text-align: center; margin: 30px 0;'>
                  <a href='${activationUrl}' style='background-color: #001F3F; color: #ffffff; padding: 14px 28px; border-radius: 8px; text-decoration: none; font-weight: bold; display: inline-block;'>Activate Faculty Account</a>
                </div>
              </div>`,
        });
    } catch (mailErr) {
        console.error('Failed to send Faculty invitation email:', mailErr);
    }

    return { success: true, invitationId: invRef.id };
});

export const createSubject = onCall(async (request) => {
    const { institutionId, courseId, departmentId, name, code, description, credits, semester } = request.data || {};
    if (!institutionId || !departmentId || !name || !code) {
        throw new HttpsError('invalid-argument', 'Institution ID, Department ID, Subject Name, and Code are required.');
    }

    const subjectRef = db.collection('colleges').doc(institutionId).collection('subjects').doc();
    await subjectRef.set({
        id: subjectRef.id,
        institution_id: institutionId,
        course_id: courseId || '',
        department_id: departmentId,
        name: name.trim(),
        code: code.trim().toUpperCase(),
        description: description || '',
        credits: credits || 3,
        semester: semester || '1',
        status: 'active',
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
    });

    return { success: true, subjectId: subjectRef.id };
});

export const createTeachingAssignment = onCall(async (request) => {
    const { institutionId, courseId, departmentId, facultyId, subjectId, sectionId, academicYear, semester } = request.data || {};
    if (!institutionId || !departmentId || !facultyId || !subjectId || !sectionId || !academicYear) {
        throw new HttpsError('invalid-argument', 'All assignment parameters are required.');
    }

    const apptRef = db.collection('colleges').doc(institutionId).collection('teaching_assignments').doc();
    await apptRef.set({
        id: apptRef.id,
        institution_id: institutionId,
        course_id: courseId || '',
        department_id: departmentId,
        faculty_id: facultyId,
        subject_id: subjectId,
        section_id: sectionId,
        academic_year: academicYear,
        semester: semester || '1',
        status: 'active',
        created_at: FieldValue.serverTimestamp(),
    });

    return { success: true, assignmentId: apptRef.id };
});
