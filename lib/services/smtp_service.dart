import 'dart:async';
import 'package:mailer/mailer.dart';
import '../core/config/smtp_config.dart';
import '../core/validators/email_domain_validator.dart';

enum EmailDeliverabilityStatus {
  deliverable,
  rejected,
  temporaryFailure,
  unknown,
}

class EmailDeliverabilityResult {
  final EmailDeliverabilityStatus status;
  final String message;

  const EmailDeliverabilityResult({
    required this.status,
    required this.message,
  });

  bool get isDeliverable =>
      status == EmailDeliverabilityStatus.deliverable ||
          status == EmailDeliverabilityStatus.unknown;

  bool get isRejected => status == EmailDeliverabilityStatus.rejected;
}

class SmtpService {
  /// Instantly checks domain syntax and disposable providers before OTP dispatch.
  static Future<EmailDeliverabilityResult> checkDeliverability(
      String recipientEmail) async {
    final email = recipientEmail.trim().toLowerCase();

    // 1. Strict Syntax & Personal Provider Check (Instant Local Validation)
    final domainValidation = EmailDomainValidator.validate(email);
    if (!domainValidation.isValid) {
      return EmailDeliverabilityResult(
        status: EmailDeliverabilityStatus.rejected,
        message: domainValidation.errorMessage ??
            'Please enter a valid official college/institute email address.',
      );
    }

    // 2. We skip the heavy HTTP API and TCP probes.
    // If the mailbox doesn't exist, the actual `send()` method below
    // will throw an exception much faster than sequential API polling.
    return const EmailDeliverabilityResult(
      status: EmailDeliverabilityStatus.deliverable,
      message: 'Valid format',
    );
  }

  /// Sends an official HTML OTP verification email over TLS/SSL SMTP connection.
  static Future<bool> sendOtpEmail({
    required String recipientEmail,
    required String recipientName,
    required String otpCode,
    String? customHost,
    int? customPort,
    String? customUsername,
    String? customPassword,
  }) async {

    // DELIVERABILITY CHECK REMOVED: Controller handles this validation.

    final smtpServer = SmtpConfig.getSmtpServer(
      host: customHost ?? SmtpConfig.host,
      port: customPort ?? SmtpConfig.port,
      username: customUsername ?? SmtpConfig.username,
      password: customPassword ?? SmtpConfig.password,
    );

    final htmlBody = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>Universtree Verification</title>
</head>
<body style="font-family: Arial, Helvetica, sans-serif; background-color: #f4f6f9; margin: 0; padding: 24px;">
  <div style="max-width: 560px; margin: 0 auto; background-color: #ffffff; padding: 32px; border-radius: 12px; border: 1px solid #e2e8f0; box-shadow: 0 4px 6px -1px rgba(0,0,0,0.05);">
    <h2 style="color: #0f172a; margin-top: 0; font-size: 22px; font-weight: bold;">Universtree</h2>
    <p style="color: #64748b; font-size: 13px; margin-top: -8px;">Where Campus Comes Together.</p>
    <hr style="border: 0; border-top: 1px solid #e2e8f0; margin: 20px 0;" />
    
    <p style="font-size: 15px; color: #334155;">Dear <strong>$recipientName</strong>,</p>
    <p style="font-size: 14px; color: #334155; line-height: 1.5;">
      Your official 6-digit verification code for institution registration on Universtree is:
    </p>
    
    <div style="background-color: #f1f5f9; padding: 18px; border-radius: 8px; text-align: center; margin: 24px 0;">
      <span style="font-size: 32px; font-weight: bold; letter-spacing: 8px; color: #2563eb;">$otpCode</span>
    </div>
    
    <p style="font-size: 13px; color: #64748b; line-height: 1.5;">
      This code expires in <strong>10 minutes</strong>. For security reasons, please do not share this code with anyone.
    </p>
    
    <hr style="border: 0; border-top: 1px solid #f1f5f9; margin: 24px 0;" />
    
    <p style="font-size: 12px; color: #94a3b8; margin: 0;">
      If you did not initiate this institution registration request, you can safely ignore this email.
    </p>
  </div>
</body>
</html>
''';

    final message = Message()
      ..from = Address(SmtpConfig.fromEmail, SmtpConfig.fromName)
      ..recipients.add(recipientEmail)
      ..subject =
          '[UNIVERSTREE] Official Institution Registration Verification Code'
      ..html = htmlBody;

    try {
      final sendReport = await send(message, smtpServer);
      return sendReport.toString().isNotEmpty;
    } on MailerException catch (e) {
      throw Exception('SMTP Server rejected connection: ${e.message}');
    } catch (e) {
      throw Exception('Email delivery failed: $e');
    }
  }
}