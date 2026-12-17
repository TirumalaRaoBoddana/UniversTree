import { onCall, HttpsError } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';
import * as crypto from 'crypto';
import * as nodemailer from 'nodemailer';

if (!admin.apps.length) {
    admin.initializeApp();
}

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;

// Helper to derive SHA-256 token hash
function hashToken(token: string): string {
    return crypto.createHash('sha256').update(token).digest('hex');
}

function escapeHtml(value: string): string {
    return String(value || '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

function isValidEmailFormat(email: string): boolean {
    return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

async function assertCollegeDomainEmail(institutionId: string, cleanEmail: string) {
    if (!isValidEmailFormat(cleanEmail)) {
        throw new HttpsError('invalid-argument', `Invalid email address: ${cleanEmail}`);
    }
    const collegeSnap = await db.collection('colleges').doc(institutionId).get();
    if (collegeSnap.exists) {
        const cData = collegeSnap.data() || {};
        const domain = String(cData.domain || cData.officialDomain || '').trim().toLowerCase();
        if (domain && !cleanEmail.endsWith(`@${domain}`)) {
            throw new HttpsError(
                'invalid-argument',
                `Email "${cleanEmail}" must belong to the official institutional domain @${domain}.`
            );
        }
    }
}

// Security Helper: Ensure caller is College Admin for this institution
async function verifyCollegeAdmin(request: any, institutionId: string) {
    if (!request.auth) {
        throw new HttpsError('unauthenticated', 'User must be authenticated.');
    }
    const uid = request.auth.uid;
    const userDoc = await db.collection('users').doc(uid).get();

    if (!userDoc.exists) {
        throw new HttpsError('permission-denied', 'User profile not found.');
    }

    const userData = userDoc.data()!;
    const role = (userData.role || '').toLowerCase();
    const collegeId = userData.college_id || userData.tenant_id || '';

    const isPlatformAdmin = request.auth.token.platformAdmin === true || role === 'platform_admin' || role === 'super_admin';

    if (!isPlatformAdmin) {
        if (role !== 'college_admin' || collegeId !== institutionId) {
            throw new HttpsError('permission-denied', 'Only authorized College Administrators can manage hierarchy setup.');
        }
    }
}

// Pooled transporter cached across warm invocations to avoid repeated TLS/SMTP handshakes
let cachedTransporter: nodemailer.Transporter | null = null;
let cachedTransporterKey = '';

function getTransporter() {
    const host = process.env.SMTP_HOST || 'smtp.gmail.com';
    const port = parseInt(process.env.SMTP_PORT || '587', 10);
    const user = process.env.SMTP_USER || process.env.SMTP_USERNAME || process.env.SMTP_FROM_EMAIL || '';
    const pass = process.env.SMTP_PASS || process.env.SMTP_PASSWORD || '';

    if (!user || !pass) {
        throw new HttpsError('failed-precondition', 'Email delivery service is not configured on the server.');
    }

    const key = `${host}:${port}:${user}`;
    if (cachedTransporter && cachedTransporterKey === key) {
        return cachedTransporter;
    }

    cachedTransporter = nodemailer.createTransport({
        pool: true,
        maxConnections: 3,
        host,
        port,
        secure: port === 465,
        auth: {
            user,
            pass,
        },
    });
    cachedTransporterKey = key;
    return cachedTransporter;
}

// ============================================================================
// 1. ACADEMIC PROGRAM CREATION
// ============================================================================

export const createCourse = onCall(async (request) => {
    const { institutionId, name, code, description, type } = request.data || {};
    if (!institutionId || !name || !code) {
        throw new HttpsError('invalid-argument', 'Institution ID, Name, and Code are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const courseRef = db.collection('colleges').doc(institutionId).collection('courses').doc();
    await courseRef.set({
        id: courseRef.id,
        institution_id: institutionId,
        name: name.trim(),
        code: code.trim().toUpperCase(),
        description: description ? description.trim() : '',
        type: type || 'Independent',
        status: 'active',
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
    });

    return { success: true, courseId: courseRef.id };
});

// ============================================================================
// 2. PROGRAM STAGE CREATION
// ============================================================================

export const createStage = onCall(async (request) => {
    const { institutionId, courseId, name, sequence, duration, hasAcademicUnits } = request.data || {};
    if (!institutionId || !courseId || !name) {
        throw new HttpsError('invalid-argument', 'Institution ID, Course ID, and Name are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const stageRef = db.collection('colleges').doc(institutionId).collection('stages').doc();
    await stageRef.set({
        id: stageRef.id,
        institution_id: institutionId,
        course_id: courseId,
        name: name.trim(),
        sequence: sequence || 1,
        duration: duration || '',
        has_academic_units: hasAcademicUnits !== false,
        status: 'active',
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
    });

    return { success: true, stageId: stageRef.id };
});

// ============================================================================
// 3. ACADEMIC UNIT / DEPARTMENT CREATION
// ============================================================================

export const createDepartment = onCall(async (request) => {
    const { institutionId, courseId, stageId, name, code, description, unitType } = request.data || {};
    if (!institutionId || !courseId || !name || !code) {
        throw new HttpsError('invalid-argument', 'Institution ID, Course ID, Name, and Code are required.');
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
        unit_type: unitType || 'Department',
        description: description ? description.trim() : '',
        status: 'active',
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
    });

    return { success: true, departmentId: deptRef.id };
});

// ============================================================================
// 4. ACADEMIC SECTION CREATION
// ============================================================================

export const createSection = onCall(async (request) => {
    const { institutionId, courseId, stageId, departmentId, name, code, academicYear, stageStudyYear, programStudyYear, semester } = request.data || {};
    if (!institutionId || !courseId || !name || !code) {
        throw new HttpsError('invalid-argument', 'Institution ID, Course ID, Name, and Code are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const sectionRef = db.collection('colleges').doc(institutionId).collection('sections').doc();
    await sectionRef.set({
        id: sectionRef.id,
        institution_id: institutionId,
        course_id: courseId,
        stage_id: stageId || '',
        department_id: departmentId || '',
        name: name.trim(),
        code: code.trim().toUpperCase(),
        academic_year: academicYear || '2026-2027',
        stage_study_year: stageStudyYear || 1,
        program_study_year: programStudyYear || 1,
        semester: semester || '1',
        capacity: 60,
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
    callerUid?: string,
    stageId?: string
) {
    const cleanEmail = email.trim().toLowerCase();
    await assertCollegeDomainEmail(institutionId, cleanEmail);
    let resolvedStageId = stageId || '';

    if (departmentId && departmentId.trim() !== '') {
        const deptRef = db.collection('colleges').doc(institutionId).collection('departments').doc(departmentId);
        const deptSnap = await deptRef.get();
        if (deptSnap.exists) {
            const deptData = deptSnap.data()!;
            if (deptData.hod_faculty_id) {
                throw new HttpsError('failed-precondition', 'An active HOD is already appointed for this department. Replace the HOD first.');
            }
            resolvedStageId = deptData.stage_id || resolvedStageId;
        }
    } else if (resolvedStageId && resolvedStageId.trim() !== '') {
        const stageRef = db.collection('colleges').doc(institutionId).collection('stages').doc(resolvedStageId);
        const stageSnap = await stageRef.get();
        if (stageSnap.exists) {
            const stageData = stageSnap.data()!;
            if (stageData.hod_faculty_id) {
                throw new HttpsError('failed-precondition', 'An active Coordinator is already appointed for this stage.');
            }
        }
    } else {
        throw new HttpsError('invalid-argument', 'Either Department ID or Stage ID is required.');
    }

    const rawToken = crypto.randomBytes(32).toString('hex');
    const hashedToken = hashToken(rawToken);
    const invRef = db.collection('colleges').doc(institutionId).collection('faculty_invitations').doc();
    const invitationId = invRef.id;

    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + 7);

    await invRef.set({
        id: invitationId,
        institution_id: institutionId,
        course_id: courseId,
        stage_id: resolvedStageId,
        department_id: departmentId || '',
        full_name: fullName.trim(),
        email: cleanEmail,
        designation,
        employment_type: employmentType || 'full_time',
        specializations: specializations || [],
        role: departmentId ? 'hod' : 'stage_coordinator',
        hashed_token: hashedToken,
        status: 'pending',
        invited_by_uid: callerUid || 'admin',
        created_at: FieldValue.serverTimestamp(),
        expires_at: admin.firestore.Timestamp.fromDate(expiresAt),
    });

    // Send leadership invitation email with verified sender fallback and delivery status
    let emailSent = false;
    try {
        const smtpEmail = process.env.SMTP_FROM_EMAIL || process.env.SMTP_USER || process.env.SMTP_USERNAME || '';
        const transporter = getTransporter();
        const activationUrl = `https://universtree-3d91e.web.app/auth/activate-faculty?invitationId=${invitationId}&token=${rawToken}&institutionId=${encodeURIComponent(institutionId)}`;

        await transporter.sendMail({
            from: `"Universtree Onboarding" <${smtpEmail}>`,
            to: cleanEmail,
            subject: `Action Required: Leadership Invitation for ${fullName.trim()}`,
            html: `<div style="font-family: Arial, sans-serif; padding: 20px;">
                <h2>Welcome to Universtree Leadership</h2>
                <p>Hello <strong>${escapeHtml(fullName.trim())}</strong>,</p>
                <p>You have been appointed as <strong>${escapeHtml(designation.trim())}</strong> (${departmentId ? 'HOD' : 'Stage Coordinator'}) at your institution.</p>
                <p><a href="${activationUrl}" style="background-color: #0d6efd; color: white; padding: 10px 20px; text-decoration: none; border-radius: 5px;">Activate Account & Set Password</a></p>
              </div>`,
        });
        emailSent = true;
    } catch (mailErr) {
        console.error('Failed to send leadership invitation email:', mailErr);
    }

    return { success: true, invitationId, emailSent };
}

export const inviteHod = onCall(async (request) => {
    const { institutionId, courseId, departmentId, stageId, fullName, email, designation, employmentType, specializations } = request.data || {};
    if (!institutionId || !courseId || !fullName || !email || !designation) {
        throw new HttpsError('invalid-argument', 'Institution ID, Course ID, Full Name, Email, and Designation are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    return await doInviteHod(
        institutionId,
        courseId,
        departmentId || '',
        fullName,
        email,
        designation,
        employmentType,
        specializations,
        request.auth?.uid,
        stageId || ''
    );
});

export const replaceDepartmentHod = onCall(async (request) => {
    const { institutionId, departmentId, newHodName, newHodEmail, newHodDesignation } = request.data || {};
    if (!institutionId || !departmentId || !newHodName || !newHodEmail || !newHodDesignation) {
        throw new HttpsError('invalid-argument', 'Institution ID, Department ID, New HOD Name, Email, and Designation are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const deptRef = db.collection('colleges').doc(institutionId).collection('departments').doc(departmentId);
    let oldHodEmail = '';

    await db.runTransaction(async (transaction) => {
        const deptSnap = await transaction.get(deptRef);
        if (!deptSnap.exists) throw new HttpsError('not-found', 'Department not found.');

        const deptData = deptSnap.data()!;
        if (!deptData.hod_faculty_id) {
            throw new HttpsError('failed-precondition', 'No active HOD exists for this department to replace.');
        }

        const oldFacultyRef = db.collection('colleges').doc(institutionId).collection('faculty_profiles').doc(deptData.hod_faculty_id);
        const oldFacultySnap = await transaction.get(oldFacultyRef);
        if (oldFacultySnap.exists) {
            oldHodEmail = oldFacultySnap.data()!.email || '';
            transaction.update(oldFacultyRef, {
                roles: FieldValue.arrayRemove('HOD'),
                updated_at: FieldValue.serverTimestamp(),
            });
        }

        transaction.update(deptRef, {
            hod_faculty_id: FieldValue.delete(),
            updated_at: FieldValue.serverTimestamp(),
        });
    });

    const res = await doInviteHod(
        institutionId,
        '', // courseId will be resolved if needed or passed
        departmentId,
        newHodName,
        newHodEmail,
        newHodDesignation,
        'full_time',
        [],
        request.auth?.uid
    );

    return { success: true, invitationId: res.invitationId, previousHodEmail: oldHodEmail };
});

export const inviteFaculty = onCall(async (request) => {
    const { institutionId, courseId, departmentId, fullName, email, designation, employmentType, specializations } = request.data || {};
    if (!institutionId || !courseId || !departmentId || !fullName || !email || !designation) {
        throw new HttpsError('invalid-argument', 'Institution ID, Course ID, Department ID, Full Name, Email, and Designation are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const cleanEmail = email.trim().toLowerCase();
    const rawToken = crypto.randomBytes(32).toString('hex');
    const hashedToken = hashToken(rawToken);
    const invRef = db.collection('colleges').doc(institutionId).collection('faculty_invitations').doc();
    const invitationId = invRef.id;

    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + 7);

    await invRef.set({
        id: invitationId,
        institution_id: institutionId,
        course_id: courseId,
        department_id: departmentId,
        full_name: fullName.trim(),
        email: cleanEmail,
        designation,
        employment_type: employmentType || 'full_time',
        specializations: specializations || [],
        role: 'faculty',
        hashed_token: hashedToken,
        status: 'pending',
        invited_by_uid: request.auth?.uid || 'admin',
        created_at: FieldValue.serverTimestamp(),
        expires_at: admin.firestore.Timestamp.fromDate(expiresAt),
    });

    try {
        const smtpEmail = process.env.SMTP_FROM_EMAIL;
        const transporter = getTransporter();
        const activationUrl = `https://universtree-3d91e.web.app/auth/activate-faculty?invitationId=${invitationId}&token=${rawToken}&institutionId=${encodeURIComponent(institutionId)}`;

        await transporter.sendMail({
            from: `"Universtree Onboarding" <${smtpEmail}>`,
            to: cleanEmail,
            subject: `Action Required: Faculty Onboarding Invitation for ${fullName}`,
            html: `<div style="font-family: Arial, sans-serif; padding: 20px;">
                <h2>Welcome to Universtree</h2>
                <p>Hello <strong>${fullName}</strong>,</p>
                <p>You have been invited as <strong>${designation}</strong> at your institution.</p>
                <p><a href="${activationUrl}" style="background-color: #0d6efd; color: white; padding: 10px 20px; text-decoration: none; border-radius: 5px;">Activate Account & Set Password</a></p>
              </div>`,
        });
    } catch (mailErr) {
        console.error('Failed to send faculty invitation email:', mailErr);
    }

    return { success: true, invitationId };
});

export const createSubject = onCall(async (request) => {
    const { institutionId, courseId, departmentId, name, code, description, credits, semester } = request.data || {};
    if (!institutionId || !courseId || !departmentId || !name || !code) {
        throw new HttpsError('invalid-argument', 'Institution ID, Course ID, Department ID, Name, and Code are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const subjectRef = db.collection('colleges').doc(institutionId).collection('subjects').doc();
    await subjectRef.set({
        id: subjectRef.id,
        institution_id: institutionId,
        course_id: courseId,
        department_id: departmentId,
        name: name.trim(),
        code: code.trim().toUpperCase(),
        description: description ? description.trim() : '',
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
    if (!institutionId || !courseId || !departmentId || !facultyId || !subjectId || !sectionId) {
        throw new HttpsError('invalid-argument', 'Institution ID, Course ID, Department ID, Faculty ID, Subject ID, and Section ID are required.');
    }
    await verifyCollegeAdmin(request, institutionId);

    const assignRef = db.collection('colleges').doc(institutionId).collection('teaching_assignments').doc();
    await assignRef.set({
        id: assignRef.id,
        institution_id: institutionId,
        course_id: courseId,
        department_id: departmentId,
        faculty_id: facultyId,
        subject_id: subjectId,
        section_id: sectionId,
        academic_year: academicYear || '2026-2027',
        semester: semester || '1',
        status: 'active',
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
    });

    return { success: true, assignmentId: assignRef.id };
});

// ============================================================================
// 6. COLLEGE REGISTRATION EMAIL OTP, GOVERNANCE REVIEW & INVITATION ACTIVATION
// ============================================================================

const BLOCKED_PERSONAL_EMAIL_DOMAINS = new Set([
    'gmail.com', 'yahoo.com', 'ymail.com', 'yahoo.co.in', 'yahoo.co.uk',
    'hotmail.com', 'outlook.com', 'live.com', 'msn.com', 'icloud.com',
    'me.com', 'mac.com', 'proton.me', 'protonmail.com', 'mail.com',
    'gmx.com', 'aol.com', 'zoho.com', 'rediffmail.com', 'yandex.com',
    'inbox.com', 'fastmail.com', 'duck.com',
]);

const INSTITUTIONAL_TLDS = [
    '.edu', '.ac.in', '.edu.in', '.res.in', '.school.in', '.ac.uk',
    '.edu.au', '.edu.sg', '.ac.jp', '.edu.cn', '.ac.za', '.edu.ng',
    '.edu.pk', '.edu.ph', '.edu.ca', '.ac.nz', '.edu.my',
];

const INSTITUTIONAL_KEYWORDS = [
    'univ', 'college', 'inst', 'academy', 'campus', 'polytechnic',
    'education', 'school', 'iit', 'nit', 'bits', 'iiit', 'vit', 'srm', 'lpu', 'amity',
];

function validateInstitutionalEmail(rawEmail: unknown): string {
    const email = typeof rawEmail === 'string' ? rawEmail.trim().toLowerCase() : '';
    const emailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/;
    if (!email || !emailRegex.test(email)) {
        throw new HttpsError('invalid-argument', 'Please enter a valid official college or institutional email address.');
    }
    const domain = email.split('@')[1];
    if (BLOCKED_PERSONAL_EMAIL_DOMAINS.has(domain)) {
        throw new HttpsError(
            'invalid-argument',
            `Personal email addresses (@${domain}) are not allowed. Please use an official institutional email.`
        );
    }
    const hasTld = INSTITUTIONAL_TLDS.some((tld) => domain.endsWith(tld));
    const hasKeyword = INSTITUTIONAL_KEYWORDS.some((kw) => domain.includes(kw));
    if (!hasTld && !hasKeyword) {
        throw new HttpsError(
            'invalid-argument',
            'Please use an official institutional email address ending in .edu, .ac.in, or a recognized institutional domain.'
        );
    }
    return email;
}

function isPlatformAdminCaller(request: any): boolean {
    if (!request.auth || !request.auth.token) return false;
    const token = request.auth.token;
    return (
        token.platformAdmin === true ||
        token.role === 'platform_admin' ||
        token.role === 'super_admin'
    );
}

function safeEqualHex(aHex: string, bHex: string): boolean {
    if (aHex.length !== bHex.length) return false;
    try {
        return crypto.timingSafeEqual(Buffer.from(aHex, 'hex'), Buffer.from(bHex, 'hex'));
    } catch {
        return false;
    }
}

export const sendVerificationEmail = onCall(async (request) => {
    const cleanEmail = validateInstitutionalEmail(request.data?.email);
    const emailHash = hashToken(cleanEmail);
    const otpDocRef = db.collection('email_otp_verifications').doc(emailHash);

    const existingSnap = await otpDocRef.get();
    const nowMs = Date.now();
    if (existingSnap.exists) {
        const existingData = existingSnap.data()!;
        const lastSentMs = existingData.lastSentAt?.toMillis?.() ?? 0;
        const elapsedSec = Math.floor((nowMs - lastSentMs) / 1000);
        if (elapsedSec >= 0 && elapsedSec < 60) {
            throw new HttpsError(
                'resource-exhausted',
                `Please wait ${60 - elapsedSec} seconds before requesting another verification code.`
            );
        }
    }

    const otp = crypto.randomInt(100000, 1000000).toString();
    const otpHash = hashToken(`${cleanEmail}:${otp}`);
    const expiresAt = admin.firestore.Timestamp.fromMillis(nowMs + 10 * 60 * 1000);

    const transporter = getTransporter();
    const fromEmail = process.env.SMTP_FROM_EMAIL || process.env.SMTP_USER || process.env.SMTP_USERNAME;

    try {
        const info = await transporter.sendMail({
            from: `"Universtree" <${fromEmail}>`,
            to: cleanEmail,
            subject: 'Your Universtree verification code',
            text: `Your Universtree verification code is: ${otp}\n\nThis code expires in 10 minutes. If you did not request this code, you may safely ignore this email.`,
            html: `<!DOCTYPE html>
<html>
<body style="font-family: Arial, Helvetica, sans-serif; background-color: #f4f6f9; margin: 0; padding: 24px;">
  <div style="max-width: 560px; margin: 0 auto; background-color: #ffffff; padding: 32px; border-radius: 12px; border: 1px solid #e2e8f0;">
    <h2 style="color: #0f172a; margin-top: 0;">Universtree</h2>
    <p style="color: #64748b; font-size: 13px; margin-top: -8px;">Official Institution Registration Verification</p>
    <hr style="border: 0; border-top: 1px solid #e2e8f0; margin: 20px 0;" />
    <p style="font-size: 14px; color: #334155;">Use the following 6-digit verification code to verify ownership of your institutional email address:</p>
    <div style="background-color: #f1f5f9; padding: 18px; border-radius: 8px; text-align: center; margin: 24px 0;">
      <span style="font-size: 32px; font-weight: bold; letter-spacing: 8px; color: #2563eb;">${otp}</span>
    </div>
    <p style="font-size: 13px; color: #64748b;">This code expires in <strong>10 minutes</strong>. If you did not request this code, you may safely ignore this email.</p>
  </div>
</body>
</html>`,
        });
        console.log('sendVerificationEmail dispatched:', {
            to: cleanEmail,
            from: fromEmail,
            messageId: info.messageId,
            accepted: info.accepted,
            rejected: info.rejected,
            response: info.response,
        });
    } catch (err) {
        console.error('sendVerificationEmail SMTP failure:', err);
        throw new HttpsError(
            'unavailable',
            'We could not deliver the verification email right now. Please verify the address and try again.'
        );
    }

    await otpDocRef.set({
        email: cleanEmail,
        otpHash,
        expiresAt,
        attempts: 0,
        maxAttempts: 5,
        verified: false,
        lastSentAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
    });

    return { success: true };
});

export const verifyEmailOtp = onCall(async (request) => {
    const cleanEmail = validateInstitutionalEmail(request.data?.email);
    const submittedCode = String(request.data?.code ?? request.data?.otp ?? '').trim();

    if (!/^\d{6}$/.test(submittedCode)) {
        throw new HttpsError('invalid-argument', 'Please enter a valid 6-digit verification code.');
    }

    const emailHash = hashToken(cleanEmail);
    const otpDocRef = db.collection('email_otp_verifications').doc(emailHash);
    const snap = await otpDocRef.get();

    if (!snap.exists) {
        throw new HttpsError('not-found', 'No active verification code found. Please request a new code.');
    }

    const data = snap.data()!;
    if (data.verified === true && !data.otpHash) {
        return { verified: true, success: true };
    }

    const expiresAtMs = data.expiresAt?.toMillis?.() ?? 0;
    if (!expiresAtMs || Date.now() > expiresAtMs) {
        throw new HttpsError('deadline-exceeded', 'This verification code has expired. Please request a new code.');
    }

    const attempts = Number(data.attempts || 0);
    const maxAttempts = Number(data.maxAttempts || 5);
    if (attempts >= maxAttempts) {
        throw new HttpsError('resource-exhausted', 'Too many failed attempts. Please request a new verification code.');
    }

    const expectedHash = String(data.otpHash || '');
    const actualHash = hashToken(`${cleanEmail}:${submittedCode}`);

    if (!expectedHash || !safeEqualHex(expectedHash, actualHash)) {
        await otpDocRef.update({
            attempts: FieldValue.increment(1),
            updatedAt: FieldValue.serverTimestamp(),
        });
        throw new HttpsError('invalid-argument', 'The verification code is incorrect. Please check your email and try again.');
    }

    await otpDocRef.update({
        verified: true,
        verifiedAt: FieldValue.serverTimestamp(),
        otpHash: FieldValue.delete(),
        updatedAt: FieldValue.serverTimestamp(),
    });

    return { verified: true, success: true };
});

export const reviewCollegeRegistration = onCall(async (request) => {
    if (!request.auth) {
        throw new HttpsError('unauthenticated', 'Authentication is required.');
    }
    if (!isPlatformAdminCaller(request)) {
        throw new HttpsError('permission-denied', 'Only authorized Platform Administrators can review college registrations.');
    }

    const payload = request.data || {};
    const applicationId = String(payload.applicationId || payload.requestId || '').trim();
    const rawAction = String(payload.action || payload.status || '').trim().toUpperCase();
    const notes = typeof payload.notes === 'string' ? payload.notes.trim() : '';
    const checklist = payload.checklist && typeof payload.checklist === 'object' ? payload.checklist : undefined;

    if (!applicationId || !rawAction) {
        throw new HttpsError('invalid-argument', 'Application ID and action are required.');
    }

    const allowedActions = new Set(['APPROVE', 'REJECT', 'REQUEST_CHANGES', 'START_REVIEW', 'UNDER_REVIEW']);
    if (!allowedActions.has(rawAction)) {
        throw new HttpsError('invalid-argument', `Unsupported review action: ${rawAction}`);
    }

    if ((rawAction === 'REJECT' || rawAction === 'REQUEST_CHANGES') && notes.length < 5) {
        throw new HttpsError('invalid-argument', 'Please provide at least 5 characters of notes explaining this decision.');
    }

    const reviewerUid = request.auth.uid;
    const reviewerEmail = request.auth.token?.email || '';
    const regRef = db.collection('college_registration_requests').doc(applicationId);

    type ReviewResultSummary = {
        previousStatus: string;
        newStatus: string;
        applicantUid: string;
        recipientEmail: string;
        recipientName: string;
        institutionName: string;
        officialDomain: string;
        collegeId?: string;
        invitationId?: string;
        rawActivationToken?: string;
    };

    const summary = await db.runTransaction<ReviewResultSummary>(async (transaction) => {
        const regSnap = await transaction.get(regRef);
        if (!regSnap.exists || !regSnap.data()) {
            throw new HttpsError('not-found', 'Registration application was not found.');
        }

        const regData = regSnap.data()!;
        const currentStatus = String(regData.status || 'draft').toLowerCase();

        if (currentStatus === 'approved' || currentStatus === 'rejected' || currentStatus === 'cancelled') {
            throw new HttpsError('failed-precondition', `This request is already finalized (${currentStatus}) and cannot be modified.`);
        }

        const reviewableStatuses = new Set(['submitted', 'resubmitted', 'under_review']);
        const rejectableStatuses = new Set(['submitted', 'resubmitted', 'under_review', 'additional_information_required']);

        if (rawAction === 'REJECT') {
            if (!rejectableStatuses.has(currentStatus)) {
                throw new HttpsError('failed-precondition', `Cannot reject a registration in status "${currentStatus}".`);
            }
        } else {
            if (!reviewableStatuses.has(currentStatus)) {
                throw new HttpsError('failed-precondition', `Cannot perform ${rawAction} on a registration in status "${currentStatus}".`);
            }
        }

        const rep = regData.representative || {};
        const inst = regData.institution || {};
        const loc = regData.location || {};
        const docs = Array.isArray(regData.documents) ? regData.documents : [];
        const applicantUid = String(regData.applicantUid || '');
        const recipientEmail = String(rep.email || '').trim().toLowerCase();
        const recipientName = String(rep.fullName || 'Institutional Representative').trim();
        const institutionName = String(inst.name || 'Your Institution').trim();
        const officialDomain = String(inst.officialDomain || '').trim().toLowerCase();

        if (rawAction === 'START_REVIEW' || rawAction === 'UNDER_REVIEW') {
            transaction.update(regRef, {
                status: 'under_review',
                updatedAt: FieldValue.serverTimestamp(),
                'review.reviewerUid': reviewerUid,
            });
            transaction.set(regRef.collection('audit_logs').doc(), {
                action: 'review_started',
                from: currentStatus,
                to: 'under_review',
                performedBy: reviewerUid,
                metadata: { notes },
                timestamp: FieldValue.serverTimestamp(),
            });
            return {
                previousStatus: currentStatus,
                newStatus: 'under_review',
                applicantUid,
                recipientEmail,
                recipientName,
                institutionName,
                officialDomain,
            };
        }

        if (rawAction === 'REQUEST_CHANGES') {
            transaction.update(regRef, {
                status: 'additional_information_required',
                updatedAt: FieldValue.serverTimestamp(),
                'review.reviewedAt': FieldValue.serverTimestamp(),
                'review.reviewerUid': reviewerUid,
                'review.reviewerNotes': notes,
                'review.requestedChanges': notes,
                ...(checklist ? { 'review.checklist': checklist } : {}),
            });
            transaction.set(regRef.collection('audit_logs').doc(), {
                action: 'changes_requested',
                from: currentStatus,
                to: 'additional_information_required',
                performedBy: reviewerUid,
                metadata: { notes },
                timestamp: FieldValue.serverTimestamp(),
            });
            transaction.set(db.collection('admin_audit_logs').doc(), {
                action: 'COLLEGE_REGISTRATION_CHANGES_REQUESTED',
                performedBy: reviewerUid,
                adminEmail: reviewerEmail,
                metadata: { applicationId, institutionName, officialDomain, notes },
                timestamp: FieldValue.serverTimestamp(),
            });
            return {
                previousStatus: currentStatus,
                newStatus: 'additional_information_required',
                applicantUid,
                recipientEmail,
                recipientName,
                institutionName,
                officialDomain,
            };
        }

        if (rawAction === 'REJECT') {
            if (officialDomain) {
                const domainRef = db.collection('registered_domains').doc(officialDomain);
                const domainSnap = await transaction.get(domainRef);
                if (domainSnap.exists && domainSnap.data()?.requestId === applicationId) {
                    transaction.delete(domainRef);
                }
            }

            transaction.update(regRef, {
                status: 'rejected',
                updatedAt: FieldValue.serverTimestamp(),
                'review.reviewedAt': FieldValue.serverTimestamp(),
                'review.reviewerUid': reviewerUid,
                'review.reviewerNotes': notes,
                'review.rejectionReason': notes,
                ...(checklist ? { 'review.checklist': checklist } : {}),
            });
            transaction.set(regRef.collection('audit_logs').doc(), {
                action: 'registration_rejected',
                from: currentStatus,
                to: 'rejected',
                performedBy: reviewerUid,
                metadata: { notes },
                timestamp: FieldValue.serverTimestamp(),
            });
            transaction.set(db.collection('admin_audit_logs').doc(), {
                action: 'COLLEGE_REGISTRATION_REJECTED',
                performedBy: reviewerUid,
                adminEmail: reviewerEmail,
                metadata: { applicationId, institutionName, officialDomain, notes },
                timestamp: FieldValue.serverTimestamp(),
            });
            return {
                previousStatus: currentStatus,
                newStatus: 'rejected',
                applicantUid,
                recipientEmail,
                recipientName,
                institutionName,
                officialDomain,
            };
        }

        // APPROVE flow
        const emailVerified = rep.emailVerified === true || regData.verification?.email?.verified === true;
        const phoneVerified = rep.phoneVerified === true || regData.verification?.phone?.verified === true;
        if (!emailVerified || !phoneVerified) {
            throw new HttpsError('failed-precondition', 'Cannot approve an application without verified email and phone.');
        }

        const hasAuthorityDoc = docs.some((d: any) => d?.type === 'Proof of Authority');
        const hasRecognitionDoc = docs.some((d: any) => d?.type === 'Institution Recognition');
        if (!hasAuthorityDoc || !hasRecognitionDoc) {
            throw new HttpsError('failed-precondition', 'Cannot approve an application missing mandatory authorization documents.');
        }

        if (!officialDomain) {
            throw new HttpsError('failed-precondition', 'Official institutional domain is missing.');
        }

        const collegeId = officialDomain.replace(/\./g, '_');
        const collegeRef = db.collection('colleges').doc(collegeId);
        const collegeSnap = await transaction.get(collegeRef);

        if (collegeSnap.exists) {
            const existingReqId = collegeSnap.data()?.registration_request_id;
            if (existingReqId && existingReqId !== applicationId) {
                throw new HttpsError('already-exists', `An institution for @${officialDomain} is already provisioned.`);
            }
        }

        const rawActivationToken = crypto.randomBytes(32).toString('hex');
        const hashedActivationToken = hashToken(rawActivationToken);
        const invRef = db.collection('institution_invitations').doc();
        const expiresAt = admin.firestore.Timestamp.fromMillis(Date.now() + 7 * 24 * 60 * 60 * 1000);

        transaction.set(collegeRef, {
            id: collegeId,
            name: institutionName,
            short_name: inst.shortName || '',
            shortName: inst.shortName || '',
            domain: officialDomain,
            official_domain: officialDomain,
            website: inst.website || '',
            websites: Array.isArray(inst.websites) ? inst.websites : [],
            campus_location: loc.formattedAddress || '',
            location: loc,
            departments: [],
            status: 'ACTIVE',
            setup_completed: false,
            admin_uid: applicantUid,
            registration_request_id: applicationId,
            approved_by: reviewerUid,
            approved_at: FieldValue.serverTimestamp(),
            created_at: FieldValue.serverTimestamp(),
            updated_at: FieldValue.serverTimestamp(),
        }, { merge: true });

        if (applicantUid) {
            const userRef = db.collection('users').doc(applicantUid);
            transaction.set(userRef, {
                uid: applicantUid,
                email: recipientEmail,
                full_name: recipientName,
                designation: rep.designation || '',
                phone_number: rep.phoneNumber || '',
                role: 'college_admin',
                verification_status: 'verified',
                college_id: collegeId,
                tenant_id: collegeId,
                updated_at: FieldValue.serverTimestamp(),
            }, { merge: true });
        }

        transaction.set(invRef, {
            id: invRef.id,
            institution_id: collegeId,
            registration_request_id: applicationId,
            email: recipientEmail,
            role: 'college_admin',
            hashed_token: hashedActivationToken,
            status: 'pending',
            created_at: FieldValue.serverTimestamp(),
            expires_at: expiresAt,
        });

        transaction.update(regRef, {
            status: 'approved',
            collegeId,
            updatedAt: FieldValue.serverTimestamp(),
            'review.reviewedAt': FieldValue.serverTimestamp(),
            'review.reviewerUid': reviewerUid,
            'review.reviewerNotes': notes,
            ...(checklist ? { 'review.checklist': checklist } : {}),
        });

        transaction.set(regRef.collection('audit_logs').doc(), {
            action: 'registration_approved',
            from: currentStatus,
            to: 'approved',
            performedBy: reviewerUid,
            metadata: { collegeId, notes },
            timestamp: FieldValue.serverTimestamp(),
        });

        transaction.set(db.collection('admin_audit_logs').doc(), {
            action: 'COLLEGE_REGISTRATION_APPROVED',
            performedBy: reviewerUid,
            adminEmail: reviewerEmail,
            metadata: { applicationId, collegeId, institutionName, officialDomain, notes },
            timestamp: FieldValue.serverTimestamp(),
        });

        return {
            previousStatus: currentStatus,
            newStatus: 'approved',
            applicantUid,
            recipientEmail,
            recipientName,
            institutionName,
            officialDomain,
            collegeId,
            invitationId: invRef.id,
            rawActivationToken,
        };
    });



    // Update Firebase Auth custom claims on approval (preserve any existing non-conflicting claims)
    if (summary.newStatus === 'approved' && summary.applicantUid && summary.collegeId) {
        try {
            const existingUser = await admin.auth().getUser(summary.applicantUid);
            const existingClaims = existingUser.customClaims || {};
            await admin.auth().setCustomUserClaims(summary.applicantUid, {
                ...existingClaims,
                role: 'college_admin',
                collegeId: summary.collegeId,
            });
        } catch (claimErr) {
            console.error('Failed to set college_admin custom claims:', claimErr);
        }
    }

    // Dispatch governance notification email (never report sent unless SMTP confirms)
    let emailSent = false;
    if (summary.recipientEmail && summary.newStatus !== 'under_review') {
        try {
            const transporter = getTransporter();
            const fromEmail = process.env.SMTP_FROM_EMAIL || process.env.SMTP_USER || process.env.SMTP_USERNAME;
            let subject = '';
            let html = '';

            if (summary.newStatus === 'approved') {
                const activationUrl = `https://universtree-3d91e.web.app/auth/activate?invitationId=${summary.invitationId}&token=${summary.rawActivationToken}`;
                subject = `[UNIVERSTREE] Approved: ${summary.institutionName} Workspace Ready`;
                html = `<div style="font-family: Arial, sans-serif; padding: 24px; max-width: 600px; margin: 0 auto;">
                    <h2 style="color: #059669;">Institution Registration Approved</h2>
                    <p>Dear <strong>${summary.recipientName}</strong>,</p>
                    <p>Your registration request (<code>${applicationId}</code>) for <strong>${summary.institutionName}</strong> (@${summary.officialDomain}) has been approved.</p>
                    <p>You can now sign in to the Universtree app with your verified institutional account to design your campus hierarchy, or activate your administrator credentials using the secure link below (valid for 7 days):</p>
                    <p style="margin: 24px 0;"><a href="${activationUrl}" style="background-color: #2563eb; color: #ffffff; padding: 12px 20px; text-decoration: none; border-radius: 8px; font-weight: bold;">Activate Administrator Workspace</a></p>
                </div>`;
            } else if (summary.newStatus === 'additional_information_required') {
                subject = `[UNIVERSTREE] Action Required: Corrections Needed for ${summary.institutionName}`;
                html = `<div style="font-family: Arial, sans-serif; padding: 24px; max-width: 600px; margin: 0 auto;">
                    <h2 style="color: #7c3aed;">Additional Information Required</h2>
                    <p>Dear <strong>${summary.recipientName}</strong>,</p>
                    <p>Our governance team reviewed your registration request (<code>${applicationId}</code>) for <strong>${summary.institutionName}</strong> and requested the following updates:</p>
                    <blockquote style="background: #f5f3ff; border-left: 4px solid #7c3aed; padding: 12px 16px; margin: 16px 0;">${notes}</blockquote>
                    <p>Please open the Universtree app to edit and resubmit your application.</p>
                </div>`;
            } else if (summary.newStatus === 'rejected') {
                subject = `[UNIVERSTREE] Registration Decision for ${summary.institutionName}`;
                html = `<div style="font-family: Arial, sans-serif; padding: 24px; max-width: 600px; margin: 0 auto;">
                    <h2 style="color: #dc2626;">Institution Registration Not Approved</h2>
                    <p>Dear <strong>${summary.recipientName}</strong>,</p>
                    <p>Your registration request (<code>${applicationId}</code>) for <strong>${summary.institutionName}</strong> was not approved at this time.</p>
                    <blockquote style="background: #fef2f2; border-left: 4px solid #dc2626; padding: 12px 16px; margin: 16px 0;">${notes}</blockquote>
                    <p>Your domain reservation (@${summary.officialDomain}) has been released. If you can address the reason above, you may start a new application in the Universtree app.</p>
                </div>`;
            }

            if (subject && html) {
                await transporter.sendMail({
                    from: `"Universtree Platform Governance" <${fromEmail}>`,
                    to: summary.recipientEmail,
                    subject,
                    html,
                });
                emailSent = true;
            }
        } catch (mailErr) {
            console.error('Failed to send registration review notification email:', mailErr);
            emailSent = false;
        }
    }

    return {
        success: true,
        status: summary.newStatus,
        collegeId: summary.collegeId || null,
        emailSent,
    };
});

export const acceptInstitutionInvitation = onCall(async (request) => {
    const { invitationId, token, password } = request.data || {};
    const cleanInvId = typeof invitationId === 'string' ? invitationId.trim() : '';
    const cleanToken = typeof token === 'string' ? token.trim() : '';
    const cleanPassword = typeof password === 'string' ? password : '';

    if (!cleanInvId || !cleanToken || !cleanPassword) {
        throw new HttpsError('invalid-argument', 'Invitation ID, Token, and Password are required.');
    }
    if (cleanPassword.length < 8) {
        throw new HttpsError('invalid-argument', 'Password must be at least 8 characters long.');
    }

    const invRef = db.collection('institution_invitations').doc(cleanInvId);
    let invitationEmail = '';
    let institutionId = '';

    await db.runTransaction(async (transaction) => {
        const invSnap = await transaction.get(invRef);
        if (!invSnap.exists || !invSnap.data()) {
            throw new HttpsError('not-found', 'Invitation was not found.');
        }

        const invData = invSnap.data()!;
        if (invData.status !== 'pending') {
            throw new HttpsError('failed-precondition', 'This invitation has already been used or revoked.');
        }

        const expiresAtMs = invData.expires_at?.toMillis?.() ?? 0;
        if (expiresAtMs && Date.now() > expiresAtMs) {
            transaction.update(invRef, { status: 'expired' });
            throw new HttpsError('deadline-exceeded', 'This invitation link has expired.');
        }

        const storedHash = String(invData.hashed_token || '');
        const providedHash = hashToken(cleanToken);
        if (!storedHash || !safeEqualHex(storedHash, providedHash)) {
            throw new HttpsError('permission-denied', 'Invalid activation token.');
        }

        invitationEmail = String(invData.email || '').trim().toLowerCase();
        institutionId = String(invData.institution_id || '').trim();

        transaction.update(invRef, {
            status: 'consumed',
            consumed_at: FieldValue.serverTimestamp(),
        });
    });

    let userRecord: admin.auth.UserRecord;
    try {
        userRecord = await admin.auth().getUserByEmail(invitationEmail);
        userRecord = await admin.auth().updateUser(userRecord.uid, {
            password: cleanPassword,
            emailVerified: true,
        });
    } catch (err: any) {
        if (err?.code === 'auth/user-not-found') {
            userRecord = await admin.auth().createUser({
                email: invitationEmail,
                password: cleanPassword,
                emailVerified: true,
            });
        } else {
            throw new HttpsError('internal', 'Failed to activate administrator credentials.');
        }
    }

    const existingClaims = userRecord.customClaims || {};
    await admin.auth().setCustomUserClaims(userRecord.uid, {
        ...existingClaims,
        role: 'college_admin',
        collegeId: institutionId,
    });

    await db.collection('users').doc(userRecord.uid).set({
        uid: userRecord.uid,
        email: invitationEmail,
        role: 'college_admin',
        verification_status: 'verified',
        college_id: institutionId,
        tenant_id: institutionId,
        updated_at: FieldValue.serverTimestamp(),
    }, { merge: true });

    return { success: true, institutionId };
});

export const acceptFacultyInvitation = onCall(async (request) => {
    const { invitationId, token, password, institutionId: providedInstitutionId } = request.data || {};
    const cleanInvId = String(invitationId || '').trim();
    const cleanToken = String(token || '').trim();
    const cleanPassword = String(password || '');

    if (!cleanInvId || !cleanToken || cleanPassword.length < 8) {
        throw new HttpsError(
            'invalid-argument',
            'Invitation ID, valid activation token, and a password of at least 8 characters are required.'
        );
    }

    let invRef: FirebaseFirestore.DocumentReference | null = null;
    if (providedInstitutionId && String(providedInstitutionId).trim() !== '') {
        invRef = db
            .collection('colleges')
            .doc(String(providedInstitutionId).trim())
            .collection('faculty_invitations')
            .doc(cleanInvId);
    } else {
        const snap = await db
            .collectionGroup('faculty_invitations')
            .where('id', '==', cleanInvId)
            .limit(1)
            .get();
        if (!snap.empty) {
            invRef = snap.docs[0].ref;
        }
    }

    if (!invRef) {
        throw new HttpsError('not-found', 'Invitation not found.');
    }

    let invData: FirebaseFirestore.DocumentData = {};
    await db.runTransaction(async (transaction) => {
        const invSnap = await transaction.get(invRef!);
        if (!invSnap.exists) {
            throw new HttpsError('not-found', 'Invitation not found.');
        }
        const data = invSnap.data()!;
        if (data.status !== 'pending') {
            throw new HttpsError('failed-precondition', `Invitation has already been ${data.status}.`);
        }
        const expiresAtMs = data.expires_at?.toMillis?.() ?? 0;
        if (expiresAtMs && Date.now() > expiresAtMs) {
            transaction.update(invRef!, { status: 'expired' });
            throw new HttpsError('deadline-exceeded', 'This invitation link has expired.');
        }

        const storedHash = String(data.hashed_token || '');
        const providedHash = hashToken(cleanToken);
        if (!storedHash || !safeEqualHex(storedHash, providedHash)) {
            throw new HttpsError('permission-denied', 'Invalid activation token.');
        }

        invData = data;
        transaction.update(invRef!, {
            status: 'accepted',
            accepted_at: FieldValue.serverTimestamp(),
        });
    });

    const institutionId = String(invData.institution_id || '').trim();
    const email = String(invData.email || '').trim().toLowerCase();
    const fullName = String(invData.full_name || '').trim();
    const role = String(invData.role || 'faculty').trim().toLowerCase();
    const courseId = String(invData.course_id || '').trim();
    const stageId = String(invData.stage_id || '').trim();
    const departmentId = String(invData.department_id || '').trim();
    const designation = String(invData.designation || 'Professor').trim();
    const employmentType = String(invData.employment_type || 'full_time').trim();

    let userRecord: admin.auth.UserRecord;
    try {
        userRecord = await admin.auth().getUserByEmail(email);
        userRecord = await admin.auth().updateUser(userRecord.uid, {
            password: cleanPassword,
            displayName: fullName || userRecord.displayName,
            emailVerified: true,
        });
    } catch (err: any) {
        if (err?.code === 'auth/user-not-found') {
            userRecord = await admin.auth().createUser({
                email,
                password: cleanPassword,
                displayName: fullName,
                emailVerified: true,
            });
        } else {
            throw new HttpsError('internal', 'Failed to activate faculty credentials.');
        }
    }

    const existingClaims = userRecord.customClaims || {};
    await admin.auth().setCustomUserClaims(userRecord.uid, {
        ...existingClaims,
        role,
        collegeId: institutionId,
        departmentId,
        stageId,
    });

    const batch = db.batch();
    batch.set(db.collection('users').doc(userRecord.uid), {
        uid: userRecord.uid,
        email,
        display_name: fullName,
        role: role === 'hod' || role === 'stage_coordinator' ? 'faculty' : role,
        leadership_role: role,
        verification_status: 'verified',
        college_id: institutionId,
        tenant_id: institutionId,
        course_id: courseId,
        stage_id: stageId,
        department_id: departmentId,
        designation,
        updated_at: FieldValue.serverTimestamp(),
    }, { merge: true });

    const collegeRef = db.collection('colleges').doc(institutionId);
    batch.set(collegeRef.collection('faculty_profiles').doc(userRecord.uid), {
        id: userRecord.uid,
        uid: userRecord.uid,
        institution_id: institutionId,
        course_id: courseId,
        stage_id: stageId,
        department_id: departmentId,
        full_name: fullName,
        email,
        designation,
        employment_type: employmentType,
        role,
        status: 'active',
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
    }, { merge: true });

    if (role === 'hod' && departmentId) {
        batch.set(collegeRef.collection('departments').doc(departmentId), {
            hod_faculty_id: userRecord.uid,
            updated_at: FieldValue.serverTimestamp(),
        }, { merge: true });
    } else if (role === 'stage_coordinator' && stageId) {
        batch.set(collegeRef.collection('stages').doc(stageId), {
            hod_faculty_id: userRecord.uid,
            updated_at: FieldValue.serverTimestamp(),
        }, { merge: true });
    }

    await batch.commit();
    return { success: true, institutionId, role, uid: userRecord.uid };
});
// ============================================================================
// 5B. ATOMIC CAMPUS HIERARCHY FINALIZATION (COURSES, STAGES, DEPTS, SECTIONS, HODS)
// ============================================================================

async function commitBatchOps(
    ops: Array<(batch: FirebaseFirestore.WriteBatch) => void>
) {
    const CHUNK_SIZE = 400;
    for (let i = 0; i < ops.length; i += CHUNK_SIZE) {
        const batch = db.batch();
        const slice = ops.slice(i, i + CHUNK_SIZE);
        for (const op of slice) {
            op(batch);
        }
        await batch.commit();
    }
}

export const finalizeCampusHierarchy = onCall(async (request) => {
    const {
        institutionId,
        courses = [],
        stages = [],
        departments = [],
        sections = [],
        hods = [],
    } = request.data || {};

    if (!institutionId || typeof institutionId !== 'string') {
        throw new HttpsError('invalid-argument', 'Institution ID is required.');
    }
    if (!Array.isArray(courses) || courses.length === 0) {
        throw new HttpsError('invalid-argument', 'At least one academic program is required.');
    }
    if (!Array.isArray(stages) || stages.length === 0) {
        throw new HttpsError('invalid-argument', 'At least one program stage is required.');
    }

    await verifyCollegeAdmin(request, institutionId);

    const collegeRef = db.collection('colleges').doc(institutionId);
    const collegeSnap = await collegeRef.get();
    if (collegeSnap.exists && collegeSnap.data()?.setup_completed === true) {
        throw new HttpsError(
            'already-exists',
            'Campus hierarchy has already been finalized for this institution.'
        );
    }

    const officialDomain = String(
        collegeSnap.data()?.domain || collegeSnap.data()?.officialDomain || ''
    ).trim().toLowerCase();

    for (const hod of Array.isArray(hods) ? hods : []) {
        const cleanEmail = String(hod.email || '').trim().toLowerCase();
        if (!cleanEmail) continue;
        if (!isValidEmailFormat(cleanEmail)) {
            throw new HttpsError('invalid-argument', `Invalid leadership email: ${cleanEmail}`);
        }
        if (officialDomain && !cleanEmail.endsWith(`@${officialDomain}`)) {
            throw new HttpsError(
                'invalid-argument',
                `Leadership email "${cleanEmail}" must belong to @${officialDomain}.`
            );
        }
    }
    const ops: Array<(batch: FirebaseFirestore.WriteBatch) => void> = [];

    const courseIdMap: Record<string, string> = {};
    const stageIdMap: Record<string, string> = {};
    const deptIdMap: Record<string, string> = {};

    // 1. Courses
    for (const course of courses) {
        const localId = String(course.id || '').trim();
        const name = String(course.name || '').trim();
        const code = String(course.code || '').trim().toUpperCase();
        if (!name || !code) continue;

        const ref = collegeRef.collection('courses').doc();
        if (localId) courseIdMap[localId] = ref.id;

        ops.push((batch) => {
            batch.set(ref, {
                id: ref.id,
                institution_id: institutionId,
                name,
                code,
                description: String(course.description || '').trim(),
                type: String(course.type || 'Independent'),
                status: 'active',
                created_at: FieldValue.serverTimestamp(),
                updated_at: FieldValue.serverTimestamp(),
            });
        });
    }

    // 2. Stages (preserving has_academic_units)
    for (const stage of stages) {
        const localId = String(stage.id || '').trim();
        const localCourseId = String(stage.courseId || stage.course_id || '').trim();
        const mappedCourseId = courseIdMap[localCourseId] || localCourseId;
        const name = String(stage.name || '').trim();
        if (!mappedCourseId || !name) continue;

        const ref = collegeRef.collection('stages').doc();
        if (localId) stageIdMap[localId] = ref.id;

        const hasAcademicUnits =
            stage.hasAcademicUnits !== undefined
                ? Boolean(stage.hasAcademicUnits)
                : stage.has_academic_units !== undefined
                    ? Boolean(stage.has_academic_units)
                    : true;

        ops.push((batch) => {
            batch.set(ref, {
                id: ref.id,
                institution_id: institutionId,
                course_id: mappedCourseId,
                name,
                sequence: Number(stage.sequence || 1),
                duration: String(stage.duration || '').trim(),
                has_academic_units: hasAcademicUnits,
                status: 'active',
                created_at: FieldValue.serverTimestamp(),
                updated_at: FieldValue.serverTimestamp(),
            });
        });
    }

    // 3. Departments / Academic Units
    for (const dept of Array.isArray(departments) ? departments : []) {
        const localId = String(dept.id || '').trim();
        const localCourseId = String(dept.courseId || dept.course_id || '').trim();
        const localStageId = String(dept.stageId || dept.stage_id || '').trim();
        const mappedCourseId = courseIdMap[localCourseId] || localCourseId;
        const mappedStageId = stageIdMap[localStageId] || localStageId;
        const name = String(dept.name || '').trim();
        const code = String(dept.code || '').trim().toUpperCase();
        if (!mappedCourseId || !name || !code) continue;

        const ref = collegeRef.collection('departments').doc();
        if (localId) deptIdMap[localId] = ref.id;

        ops.push((batch) => {
            batch.set(ref, {
                id: ref.id,
                institution_id: institutionId,
                course_id: mappedCourseId,
                stage_id: mappedStageId,
                name,
                code,
                unit_type: String(dept.unitType || dept.unit_type || 'Department'),
                description: String(dept.description || '').trim(),
                status: 'active',
                created_at: FieldValue.serverTimestamp(),
                updated_at: FieldValue.serverTimestamp(),
            });
        });
    }

    // 4. Sections
    for (const sec of Array.isArray(sections) ? sections : []) {
        const localCourseId = String(sec.courseId || sec.course_id || '').trim();
        const localStageId = String(sec.stageId || sec.stage_id || '').trim();
        const localDeptId = String(sec.departmentId || sec.department_id || '').trim();
        const mappedCourseId = courseIdMap[localCourseId] || localCourseId;
        const mappedStageId = stageIdMap[localStageId] || localStageId;
        const mappedDeptId = localDeptId ? (deptIdMap[localDeptId] || localDeptId) : '';
        const name = String(sec.name || '').trim();
        const code = String(sec.code || '').trim().toUpperCase();
        if (!mappedCourseId || !name || !code) continue;

        const ref = collegeRef.collection('sections').doc();
        ops.push((batch) => {
            batch.set(ref, {
                id: ref.id,
                institution_id: institutionId,
                course_id: mappedCourseId,
                stage_id: mappedStageId,
                department_id: mappedDeptId,
                name,
                code,
                academic_year: String(sec.academicYear || sec.academic_year || '2026-2027'),
                stage_study_year: Number(sec.stageStudyYear || sec.stage_study_year || 1),
                program_study_year: Number(sec.programStudyYear || sec.program_study_year || 1),
                semester: String(sec.semester || '1'),
                capacity: Number(sec.capacity || 60),
                status: 'active',
                created_at: FieldValue.serverTimestamp(),
                updated_at: FieldValue.serverTimestamp(),
            });
        });
    }

    // 5. Reconcile existing Step-6 invitations or create new HOD / Stage Coordinator invitations
    interface PendingEmail {
        email: string;
        fullName: string;
        designation: string;
        isHod: boolean;
        invitationId: string;
        rawToken: string;
    }
    const emailsToSend: PendingEmail[] = [];
    let invitationsReconciled = 0;
    let invitationsCreated = 0;

    for (const hod of Array.isArray(hods) ? hods : []) {
        const fullName = String(hod.fullName || '').trim();
        const cleanEmail = String(hod.email || '').trim().toLowerCase();
        if (!fullName || !cleanEmail) continue;

        const isStageCoordinator = Boolean(hod.isStageCoordinator);
        const localCourseId = String(hod.courseId || '').trim();
        const localStageId = String(hod.stageId || '').trim();
        const localDeptId = String(hod.departmentId || '').trim();

        const mappedCourseId = courseIdMap[localCourseId] || localCourseId;
        const mappedStageId = stageIdMap[localStageId] || localStageId;
        const mappedDeptId = isStageCoordinator ? '' : (localDeptId ? (deptIdMap[localDeptId] || localDeptId) : '');
        const designation = String(hod.designation || 'Professor').trim();
        const employmentType = String(hod.employmentType || 'full_time').trim();
        const existingInvitationId = String(hod.existingInvitationId || '').trim();

        if (!mappedCourseId || (!mappedDeptId && !mappedStageId)) continue;

        let reconciled = false;
        if (existingInvitationId) {
            const existingRef = collegeRef.collection('faculty_invitations').doc(existingInvitationId);
            const existingSnap = await existingRef.get();
            if (existingSnap.exists) {
                ops.push((batch) => {
                    batch.set(existingRef, {
                        course_id: mappedCourseId,
                        stage_id: mappedStageId,
                        department_id: mappedDeptId,
                        role: mappedDeptId ? 'hod' : 'stage_coordinator',
                        full_name: fullName,
                        email: cleanEmail,
                        designation,
                        employment_type: employmentType,
                        updated_at: FieldValue.serverTimestamp(),
                    }, { merge: true });
                });
                reconciled = true;
                invitationsReconciled++;
            }
        }

        if (!reconciled) {
            const rawToken = crypto.randomBytes(32).toString('hex');
            const hashedToken = hashToken(rawToken);
            const invRef = collegeRef.collection('faculty_invitations').doc();
            const expiresAt = new Date();
            expiresAt.setDate(expiresAt.getDate() + 7);

            ops.push((batch) => {
                batch.set(invRef, {
                    id: invRef.id,
                    institution_id: institutionId,
                    course_id: mappedCourseId,
                    stage_id: mappedStageId,
                    department_id: mappedDeptId,
                    full_name: fullName,
                    email: cleanEmail,
                    designation,
                    employment_type: employmentType,
                    specializations: [],
                    role: mappedDeptId ? 'hod' : 'stage_coordinator',
                    hashed_token: hashedToken,
                    status: 'pending',
                    invited_by_uid: request.auth?.uid || 'admin',
                    created_at: FieldValue.serverTimestamp(),
                    expires_at: admin.firestore.Timestamp.fromDate(expiresAt),
                });
            });

            emailsToSend.push({
                email: cleanEmail,
                fullName,
                designation,
                isHod: Boolean(mappedDeptId),
                invitationId: invRef.id,
                rawToken,
            });
            invitationsCreated++;
        }
    }

    // 6. Mark college workspace setup complete & remove server draft atomically
    ops.push((batch) => {
        batch.set(collegeRef, {
            setup_completed: true,
            status: 'ACTIVE',
            updated_at: FieldValue.serverTimestamp(),
        }, { merge: true });
        batch.delete(collegeRef.collection('config').doc('hierarchy_draft'));
    });

    await commitBatchOps(ops);

    // 7. Dispatch emails only for newly created invitations (non-blocking on SMTP failure)
    let emailsSent = 0;
    let emailsFailed = 0;
    if (emailsToSend.length > 0) {
        try {
            const smtpEmail = process.env.SMTP_FROM_EMAIL || process.env.SMTP_USER || process.env.SMTP_USERNAME || '';
            const transporter = getTransporter();
            const results = await Promise.allSettled(
                emailsToSend.map((item) => {
                    const activationUrl = `https://universtree-3d91e.web.app/auth/activate-faculty?invitationId=${item.invitationId}&token=${item.rawToken}&institutionId=${encodeURIComponent(institutionId)}`;
                    return transporter.sendMail({
                        from: `"Universtree Onboarding" <${smtpEmail}>`,
                        to: item.email,
                        subject: `Action Required: Leadership Invitation for ${item.fullName}`,
                        html: `<div style="font-family: Arial, sans-serif; padding: 20px;">
                            <h2>Welcome to Universtree Leadership</h2>
                            <p>Hello <strong>${escapeHtml(item.fullName)}</strong>,</p>
                            <p>You have been appointed as <strong>${escapeHtml(item.designation)}</strong> (${item.isHod ? 'HOD' : 'Stage Coordinator'}) at your institution.</p>
                            <p><a href="${activationUrl}" style="background-color: #0d6efd; color: white; padding: 10px 20px; text-decoration: none; border-radius: 5px;">Activate Account & Set Password</a></p>
                          </div>`,
                    });
                })
            );
            for (const r of results) {
                if (r.status === 'fulfilled') emailsSent++;
                else {
                    emailsFailed++;
                    console.error('Failed to send leadership invitation email during finalize:', r.reason);
                }
            }
        } catch (err) {
            emailsFailed = emailsToSend.length;
            console.error('SMTP transporter error during finalizeCampusHierarchy:', err);
        }
    }

    return {
        success: true,
        counts: {
            courses: Object.keys(courseIdMap).length || courses.length,
            stages: Object.keys(stageIdMap).length || stages.length,
            departments: Object.keys(deptIdMap).length,
            sections: Array.isArray(sections) ? sections.length : 0,
            invitationsReconciled,
            invitationsCreated,
            emailsSent,
            emailsFailed,
        },
        courseIdMap,
        stageIdMap,
        deptIdMap,
    };
});
