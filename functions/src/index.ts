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

// Transporter for invitation emails
function getTransporter() {
    const host = process.env.SMTP_HOST || 'smtp.gmail.com';
    const port = parseInt(process.env.SMTP_PORT || '587', 10);
    const user = process.env.SMTP_USER || process.env.SMTP_USERNAME || process.env.SMTP_FROM_EMAIL || 'universtreeapp@gmail.com';
    const pass = process.env.SMTP_PASS || process.env.SMTP_PASSWORD || 'zdcpdingwmcnkkxx';

    return nodemailer.createTransport({
        host,
        port,
        secure: port === 465,
        auth: {
            user,
            pass,
        },
    });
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
    const { institutionId, courseId, name, sequence, duration } = request.data || {};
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
        has_academic_units: true,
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

    // Send leadership invitation email
    try {
        const smtpEmail = process.env.SMTP_FROM_EMAIL;
        const transporter = getTransporter();
        const activationUrl = `https://universtree-3d91e.web.app/auth/activate-faculty?invitationId=${invitationId}&token=${rawToken}`;

        await transporter.sendMail({
            from: `"Universtree Onboarding" <${smtpEmail}>`,
            to: cleanEmail,
            subject: `Action Required: Leadership Invitation for ${fullName}`,
            html: `<div style="font-family: Arial, sans-serif; padding: 20px;">
                <h2>Welcome to Universtree Leadership</h2>
                <p>Hello <strong>${fullName}</strong>,</p>
                <p>You have been appointed as <strong>${designation}</strong> (${departmentId ? 'HOD' : 'Stage Coordinator'}) at your institution.</p>
                <p><a href="${activationUrl}" style="background-color: #0d6efd; color: white; padding: 10px 20px; text-decoration: none; border-radius: 5px;">Activate Account & Set Password</a></p>
              </div>`,
        });
    } catch (mailErr) {
        console.error('Failed to send leadership invitation email:', mailErr);
    }

    return { success: true, invitationId };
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
        const activationUrl = `https://universtree-3d91e.web.app/auth/activate-faculty?invitationId=${invitationId}&token=${rawToken}`;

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

export const sendVerificationEmail = onCall(async (request) => {
    const { email } = request.data || {};
    if (!email) throw new HttpsError('invalid-argument', 'Email is required.');
    return { success: true };
});

export const verifyEmailOtp = onCall(async (request) => {
    const { email, otp } = request.data || {};
    if (!email || !otp) throw new HttpsError('invalid-argument', 'Email and OTP are required.');
    return { success: true };
});

export const reviewCollegeRegistration = onCall(async (request) => {
    const { requestId, status } = request.data || {};
    if (!requestId || !status) throw new HttpsError('invalid-argument', 'Request ID and Status are required.');
    return { success: true };
});

export const acceptInstitutionInvitation = onCall(async (request) => {
    const { invitationId, token, password } = request.data || {};
    if (!invitationId || !token || !password) throw new HttpsError('invalid-argument', 'Invitation ID, Token, and Password are required.');
    return { success: true };
});

export const acceptFacultyInvitation = onCall(async (request) => {
    const { invitationId, token, password } = request.data || {};
    if (!invitationId || !token || !password) throw new HttpsError('invalid-argument', 'Invitation ID, Token, and Password are required.');
    return { success: true };
});
