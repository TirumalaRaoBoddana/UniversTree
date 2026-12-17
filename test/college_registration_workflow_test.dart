import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:universtree/core/validators/email_domain_validator.dart';
import 'package:universtree/models/registration_status.dart';
import 'package:universtree/services/document_upload_service.dart';
import 'package:universtree/services/verification_service.dart';

void main() {
  group('Institutional Email Domain Validation', () {
    test('Rejects consumer and personal email providers', () {
      for (final email in [
        'principal@gmail.com',
        'dean@yahoo.com',
        'registrar@outlook.com',
        'admin@hotmail.com',
        'head@proton.me',
      ]) {
        final result = EmailDomainValidator.validate(email);
        expect(result.isValid, isFalse, reason: '$email must be rejected');
        expect(result.isPersonalProvider, isTrue);
      }
    });

    test('Accepts valid institutional domains', () {
      for (final email in [
        'registrar@ceg.annauniv.edu',
        'principal@iitm.ac.in',
        'director@vit.edu.in',
        'dean@mitcollege.org',
      ]) {
        final result = EmailDomainValidator.validate(email);
        expect(result.isValid, isTrue, reason: '$email should be accepted');
        expect(result.isInstitutional, isTrue);
      }
    });

    test('Rejects malformed emails', () {
      expect(EmailDomainValidator.validate('').isValid, isFalse);
      expect(EmailDomainValidator.validate('not-an-email').isValid, isFalse);
      expect(EmailDomainValidator.validate('admin@').isValid, isFalse);
    });
  });

  group('Document Upload Format, MIME, and Size Validation', () {
    test('Enforces 10 MB maximum file size', () {
      expect(DocumentUploadService.maxFileSizeBytes, equals(10 * 1024 * 1024));
    });

    test('Maps extensions to canonical MIME types', () {
      expect(DocumentUploadService.mimeTypeForExtension('pdf'), equals('application/pdf'));
      expect(DocumentUploadService.mimeTypeForExtension('jpg'), equals('image/jpeg'));
      expect(DocumentUploadService.mimeTypeForExtension('jpeg'), equals('image/jpeg'));
      expect(DocumentUploadService.mimeTypeForExtension('png'), equals('image/png'));
    });

    test('Validates magic bytes for PDF, JPEG, and PNG and rejects spoofed files', () {
      final pdfHeader = Uint8List.fromList([0x25, 0x50, 0x44, 0x46]); // %PDF
      final jpgHeader = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);
      final pngHeader = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);
      final svgHeader = Uint8List.fromList([0x3C, 0x73, 0x76, 0x67]); // <svg

      expect(DocumentUploadService.hasValidMagicBytes('pdf', pdfHeader), isTrue);
      expect(DocumentUploadService.hasValidMagicBytes('jpg', jpgHeader), isTrue);
      expect(DocumentUploadService.hasValidMagicBytes('jpeg', jpgHeader), isTrue);
      expect(DocumentUploadService.hasValidMagicBytes('png', pngHeader), isTrue);

      // Spoofed headers rejected
      expect(DocumentUploadService.hasValidMagicBytes('pdf', jpgHeader), isFalse);
      expect(DocumentUploadService.hasValidMagicBytes('png', svgHeader), isFalse);
      expect(DocumentUploadService.hasValidMagicBytes('jpg', pdfHeader), isFalse);
    });
  });

  group('Phone Verification State Invalidation', () {
    test('Invalidates verified phone when number changes even with partial suffix overlap', () {
      final phoneService = PhoneVerificationService()
        ..markPhonePreVerified('+91 9876543210');

      expect(phoneService.isPhoneVerified, isTrue);

      // Same digits in different spacing stays verified
      phoneService.invalidateIfChanged('+919876543210');
      expect(phoneService.isPhoneVerified, isTrue);

      // Suffix-only or different number must invalidate
      phoneService.invalidateIfChanged('3210');
      expect(phoneService.isPhoneVerified, isFalse);
    });
  });

  group('Registration Status Lifecycle', () {
    test('Editable vs administrative review vs terminal classification', () {
      expect(RegistrationStatus.draft.isEditable, isTrue);
      expect(RegistrationStatus.readyForReview.isEditable, isTrue);
      expect(RegistrationStatus.additionalInformationRequired.isEditable, isTrue);

      expect(RegistrationStatus.submitted.isEditable, isFalse);
      expect(RegistrationStatus.submitted.isUnderAdministrativeReview, isTrue);
      expect(RegistrationStatus.underReview.isUnderAdministrativeReview, isTrue);
      expect(RegistrationStatus.resubmitted.isUnderAdministrativeReview, isTrue);

      expect(RegistrationStatus.approved.isTerminal, isTrue);
      expect(RegistrationStatus.rejected.isTerminal, isTrue);
      expect(RegistrationStatus.approved.isEditable, isFalse);
      expect(RegistrationStatus.rejected.isEditable, isFalse);
    });
  });
}
