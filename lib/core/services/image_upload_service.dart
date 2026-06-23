import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

/// Upload progress state
class UploadProgress {
  final double progress; // 0.0 → 1.0
  final bool isComplete;
  final String? downloadUrl;
  final String? error;

  const UploadProgress({
    this.progress = 0,
    this.isComplete = false,
    this.downloadUrl,
    this.error,
  });
}

class ImageUploadService {
  final FirebaseStorage _storage;
  ImageUploadService(this._storage);

  /// Upload an image file with progress tracking.
  /// [storagePath] e.g. 'profile_images/uid.jpg'
  /// Returns a stream of [UploadProgress].
  Stream<UploadProgress> uploadWithProgress(
    String storagePath,
    File file,
  ) async* {
    try {
      final ext = file.path.split('.').last.toLowerCase();
      final contentType = _mimeType(ext);

      final ref = _storage.ref().child(storagePath);
      final task = ref.putFile(
        file,
        SettableMetadata(contentType: contentType),
      );

      await for (final snapshot in task.snapshotEvents) {
        final progress = snapshot.bytesTransferred / snapshot.totalBytes;
        if (snapshot.state == TaskState.success) {
          final url = await snapshot.ref.getDownloadURL();
          yield UploadProgress(
            progress: 1.0,
            isComplete: true,
            downloadUrl: url,
          );
          return;
        } else if (snapshot.state == TaskState.error) {
          yield const UploadProgress(error: 'Upload failed');
          return;
        } else {
          yield UploadProgress(progress: progress.isNaN ? 0 : progress);
        }
      }
    } catch (e) {
      yield UploadProgress(error: e.toString());
    }
  }

  /// Simple one-shot upload returning the download URL.
  Future<String> upload(String storagePath, File file) async {
    final ext = file.path.split('.').last.toLowerCase();
    final contentType = _mimeType(ext);
    final ref = _storage.ref().child(storagePath);
    final task = await ref.putFile(
      file,
      SettableMetadata(contentType: contentType),
    );
    return task.ref.getDownloadURL();
  }

  String _mimeType(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      case 'doc':
      case 'docx':
        return 'application/msword';
      default:
        // Allow any file type by using generic binary stream
        return 'application/octet-stream';
    }
  }

  /// Validates file before upload: size ≤ maxMb
  String? validate(File file, {double maxMb = 5.0}) {
    final sizeBytes = file.lengthSync();
    if (sizeBytes > maxMb * 1024 * 1024) {
      return 'File must be smaller than ${maxMb.toStringAsFixed(0)} MB';
    }
    return null;
  }
}

/// Upload progress widget
class UploadProgressBar extends StatelessWidget {
  final double progress;
  const UploadProgressBar({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: Colors.grey.shade200,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Uploading… ${(progress * 100).toStringAsFixed(0)}%',
          style: const TextStyle(fontSize: 12, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
