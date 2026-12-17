import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/registration_document.dart';

class DocumentUploadService {
  FirebaseStorage get _storage => FirebaseStorage.instance;

  static const List<String> allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];
  static const int maxFileSizeBytes = 10 * 1024 * 1024;

  static bool hasValidMagicBytes(String ext, Uint8List header) {
    if (header.length < 4) return false;
    switch (ext) {
      case 'pdf':
        return header[0] == 0x25 &&
            header[1] == 0x50 &&
            header[2] == 0x44 &&
            header[3] == 0x46; // %PDF
      case 'jpg':
      case 'jpeg':
        return header[0] == 0xFF && header[1] == 0xD8 && header[2] == 0xFF;
      case 'png':
        return header[0] == 0x89 &&
            header[1] == 0x50 &&
            header[2] == 0x4E &&
            header[3] == 0x47;
      default:
        return false;
    }
  }

  static String mimeTypeForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> _validateFile(PlatformFile file) async {
    final ext = file.extension?.toLowerCase() ?? '';
    if (!allowedExtensions.contains(ext)) {
      throw Exception('Invalid file format ($ext). Only PDF, JPG, JPEG, and PNG files are allowed.');
    }
    if (file.size <= 0) {
      throw Exception('The selected file appears to be empty. Please choose a valid document.');
    }
    if (file.size > maxFileSizeBytes) {
      throw Exception('File size exceeds the 10 MB limit. Please compress your document and try again.');
    }

    Uint8List? header;
    if (file.bytes != null && file.bytes!.length >= 4) {
      header = Uint8List.sublistView(file.bytes!, 0, 4);
    } else if (file.path != null) {
      final raf = await File(file.path!).open();
      try {
        header = await raf.read(4);
      } finally {
        await raf.close();
      }
    }

    if (header != null && !hasValidMagicBytes(ext, header)) {
      throw Exception('The selected file content does not match its .$ext format. Please upload a valid PDF, JPG, or PNG document.');
    }
  }

  String _sanitizeFileName(String fileName) {
    final lastDotIndex = fileName.lastIndexOf('.');
    if (lastDotIndex == -1) {
      return fileName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    }
    final namePart = fileName.substring(0, lastDotIndex);
    final extPart = fileName.substring(lastDotIndex);
    final safeName = namePart.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return '$safeName$extPart';
  }

  Future<RegistrationDocument?> pickAndUploadDocument({
    required String requestId,
    required String documentType,
    required String uid,
    Function(double)? onProgress,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    await _validateFile(file);

    final safeFileName = _sanitizeFileName(file.name);
    final documentId = 'DOC-${DateTime.now().millisecondsSinceEpoch}';

    final storagePath = 'college_registration_requests/$requestId/documents/$documentId/$safeFileName';
    final ext = safeFileName.split('.').last.toLowerCase();
    final contentType = mimeTypeForExtension(ext);

    final ref = _storage.ref().child(storagePath);
    final metadata = SettableMetadata(
      contentType: contentType,
      customMetadata: {
        'uploadedBy': uid,
      },
    );

    UploadTask uploadTask;
    if (file.bytes != null) {
      uploadTask = ref.putData(file.bytes!, metadata);
    } else if (file.path != null) {
      uploadTask = ref.putFile(File(file.path!), metadata);
    } else {
      throw Exception('Could not read file data.');
    }

    StreamSubscription<TaskSnapshot>? progressSub;
    if (onProgress != null) {
      progressSub = uploadTask.snapshotEvents.listen((event) {
        if (event.state == TaskState.running && event.totalBytes > 0) {
          final progress = (event.bytesTransferred / event.totalBytes).clamp(0.0, 1.0);
          onProgress(progress);
        }
      });
    }

    try {
      await uploadTask;
    } finally {
      await progressSub?.cancel();
    }

    return RegistrationDocument(
      documentId: documentId,
      type: documentType,
      originalFileName: safeFileName,
      storagePath: storagePath,
      contentType: contentType,
      sizeBytes: file.size,
      uploadedAt: DateTime.now(),
      uploadedBy: uid,
      status: 'uploaded',
    );
  }

  Future<void> deleteDocument(String storagePath) async {
    if (storagePath.isEmpty) return;
    try {
      await _storage.ref().child(storagePath).delete();
    } catch (_) {
      // Ignore exception if document was already deleted or doesn't exist
    }
  }
}
