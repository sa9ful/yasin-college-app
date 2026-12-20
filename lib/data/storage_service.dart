import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/notice.dart';

/// Uploads notice attachments and app updates to Firebase Storage.
class StorageService {
  StorageService._();

  static const maxBytes = 20 * 1024 * 1024; // 20 MB

  /// Images, PDF, Word, Excel and PowerPoint files.
  static const allowedExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
  ];

  static Future<List<PlatformFile>> pickNoticeFiles(
      {bool fromGallery = false}) async {
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      type: fromGallery ? FileType.image : FileType.custom,
      allowedExtensions: fromGallery ? null : allowedExtensions,
    );
    return result?.files ?? const [];
  }

  /// Uploads [file] under `notices/{noticeId}/` and returns the attachment.
  /// [onProgress] receives values from 0 to 1.
  static Future<NoticeAttachment> uploadNoticeFile(
    String noticeId,
    PlatformFile file, {
    void Function(double)? onProgress,
  }) async {
    if (file.path == null) throw StateError('no-path');
    if (file.size > maxBytes) throw StateError('too-large');
    final safeName =
        file.name.replaceAll(RegExp(r'[^\w\.\-\u0980-\u09FF ]'), '_');
    final ref = FirebaseStorage.instance.ref(
        'notices/$noticeId/${DateTime.now().millisecondsSinceEpoch}_$safeName');
    final task = ref.putFile(File(file.path!));
    task.snapshotEvents.listen((s) {
      if (s.totalBytes > 0) onProgress?.call(s.bytesTransferred / s.totalBytes);
    });
    await task;
    return NoticeAttachment(
      name: file.name,
      url: await ref.getDownloadURL(),
      type: attachmentTypeFor(file.name),
    );
  }

  static Future<String> uploadApk(PlatformFile file, int versionCode,
      {void Function(double)? onProgress}) async {
    final ref =
        FirebaseStorage.instance.ref('releases/yasin-college-$versionCode.apk');
    final task = ref.putFile(
      File(file.path!),
      SettableMetadata(contentType: 'application/vnd.android.package-archive'),
    );
    task.snapshotEvents.listen((s) {
      if (s.totalBytes > 0) onProgress?.call(s.bytesTransferred / s.totalBytes);
    });
    await task;
    return ref.getDownloadURL();
  }
}
