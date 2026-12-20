import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../models/notice.dart';

/// Where uploaded files are kept.
///
/// * [firestore]: free Spark plan. Each file is split into ~700 KB chunks
///   in `files/{id}/chunks/{n}`. Attachment URLs look like `fsfile://{id}`.
/// * [firebase]: Firebase Storage (needs the Blaze plan).
///
/// The Super Admin switches this in the admin panel (`config/features`).
/// Old files keep working after a switch because the URL says where they are.
enum FileBackend { firestore, firebase }

class StorageService {
  StorageService._();

  static const fsScheme = 'fsfile://';
  static const _chunkSize = 700 * 1024;

  /// Max upload size per backend.
  static int maxBytesFor(FileBackend b) =>
      b == FileBackend.firestore ? 10 * 1024 * 1024 : 20 * 1024 * 1024;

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

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static DocumentReference<Map<String, dynamic>> get _features =>
      _db.doc('config/features');

  /// One read, only when staff upload something.
  static Future<FileBackend> currentBackend() async {
    try {
      final d = await _features.get();
      return d.data()?['fileStorage'] == 'firebase'
          ? FileBackend.firebase
          : FileBackend.firestore;
    } catch (_) {
      return FileBackend.firestore;
    }
  }

  static Future<void> setBackend(FileBackend b) =>
      _features.set({'fileStorage': b.name}, SetOptions(merge: true));

  static Future<List<PlatformFile>> pickNoticeFiles(
      {bool fromGallery = false}) async {
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      type: fromGallery ? FileType.image : FileType.custom,
      allowedExtensions: fromGallery ? null : allowedExtensions,
      // Shrinks photos before upload: fewer bytes, fewer chunks.
      compressionQuality: fromGallery ? 70 : 0,
    );
    return result?.files ?? const [];
  }

  static String _safe(String name) =>
      name.replaceAll(RegExp(r'[^\w\.\-\u0980-\u09FF ]'), '_');

  /// Uploads a notice attachment and returns it.
  static Future<NoticeAttachment> uploadNoticeFile(
    String noticeId,
    PlatformFile file, {
    required FileBackend backend,
    void Function(double)? onProgress,
  }) async {
    if (file.path == null) throw StateError('no-path');
    final url = await _upload(
      File(file.path!),
      name: file.name,
      backend: backend,
      storagePath:
          'notices/$noticeId/${DateTime.now().millisecondsSinceEpoch}_${_safe(file.name)}',
      onProgress: onProgress,
    );
    return NoticeAttachment(
        name: file.name, url: url, type: attachmentTypeFor(file.name));
  }

  static Future<String> uploadApk(PlatformFile file, int versionCode,
          {required FileBackend backend, void Function(double)? onProgress}) =>
      _upload(
        File(file.path!),
        name: 'yasin-college-$versionCode.apk',
        backend: backend,
        storagePath: 'releases/yasin-college-$versionCode.apk',
        contentType: 'application/vnd.android.package-archive',
        onProgress: onProgress,
        maxBytes: 150 * 1024 * 1024,
      );

  static Future<String> _upload(
    File file, {
    required String name,
    required FileBackend backend,
    required String storagePath,
    String? contentType,
    void Function(double)? onProgress,
    int? maxBytes,
  }) async {
    final size = await file.length();
    if (size > (maxBytes ?? maxBytesFor(backend))) {
      throw StateError('too-large');
    }

    if (backend == FileBackend.firebase) {
      final ref = FirebaseStorage.instance.ref(storagePath);
      final task = ref.putFile(
          file,
          contentType == null
              ? null
              : SettableMetadata(contentType: contentType));
      task.snapshotEvents.listen((s) {
        if (s.totalBytes > 0) {
          onProgress?.call(s.bytesTransferred / s.totalBytes);
        }
      });
      await task;
      return ref.getDownloadURL();
    }

    // Firestore chunks, written ~10 at a time (one batch stays under 10 MB).
    final bytes = await file.readAsBytes();
    final doc = _db.collection('files').doc();
    final total = (bytes.length / _chunkSize).ceil().clamp(1, 1 << 20);
    await doc.set({
      'name': name,
      'size': bytes.length,
      'chunks': total,
      'uploadedBy': FirebaseAuth.instance.currentUser?.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    for (var start = 0; start < total; start += 10) {
      final batch = _db.batch();
      for (var i = start; i < total && i < start + 10; i++) {
        final from = i * _chunkSize;
        final to = (from + _chunkSize).clamp(0, bytes.length);
        batch.set(doc.collection('chunks').doc('$i'), {
          'i': i,
          'data': Blob(Uint8List.sublistView(bytes, from, to)),
        });
      }
      await batch.commit();
      onProgress?.call(((start + 10).clamp(0, total)) / total);
    }
    await _usage.set({'fileBytes': FieldValue.increment(bytes.length)},
        SetOptions(merge: true));
    return '$fsScheme${doc.id}';
  }

  /// Running total of file bytes kept in the database (for the space chart).
  static DocumentReference<Map<String, dynamic>> get _usage =>
      _db.doc('stats/storage');

  /// Deletes attachment files: database chunks, or Firebase Storage files.
  /// Web links are left alone. Errors are ignored so a missing file never
  /// blocks deleting the notice.
  static Future<void> deleteFiles(Iterable<NoticeAttachment> atts) async {
    for (final a in atts) {
      try {
        if (isFirestoreFile(a.url)) {
          await deleteFirestoreFile(a.url);
        } else if (a.url.contains('firebasestorage.googleapis.com') ||
            a.url.startsWith('gs://')) {
          await FirebaseStorage.instance.refFromURL(a.url).delete();
        }
      } catch (_) {}
    }
  }

  static Future<void> deleteFirestoreFile(String url) async {
    final doc = _db.collection('files').doc(url.substring(fsScheme.length));
    final meta = (await doc.get()).data();
    if (meta == null) return;
    final total = (meta['chunks'] as num?)?.toInt() ?? 0;
    final size = (meta['size'] as num?)?.toInt() ?? 0;
    for (var start = 0; start < total; start += 400) {
      final batch = _db.batch();
      for (var i = start; i < total && i < start + 400; i++) {
        batch.delete(doc.collection('chunks').doc('$i'));
      }
      await batch.commit();
    }
    final batch = _db.batch()
      ..delete(doc)
      ..set(_usage, {'fileBytes': FieldValue.increment(-size)},
          SetOptions(merge: true));
    await batch.commit();
  }

  /// File bytes in the database. If the total was never recorded (files
  /// uploaded before v1.3), it is worked out once from the file list.
  static Future<int> fileBytes({bool recount = false}) async {
    if (!recount) {
      final s = await _usage.get(const GetOptions(source: Source.server));
      final v = (s.data()?['fileBytes'] as num?)?.toInt();
      if (v != null && v >= 0) return v;
    }
    final files = await _db.collection('files').get();
    final total = files.docs.fold<int>(
        0, (acc, d) => acc + ((d.data()['size'] as num?)?.toInt() ?? 0));
    await _usage.set({'fileBytes': total}, SetOptions(merge: true));
    return total;
  }

  static bool isFirestoreFile(String url) => url.startsWith(fsScheme);

  /// Downloads a `fsfile://` file once and keeps it on the phone, so opening
  /// it again costs no reads.
  static Future<File> downloadFirestoreFile(String url,
      {String? fileName, void Function(double)? onProgress}) async {
    final id = url.substring(fsScheme.length);
    final dir =
        Directory('${(await getApplicationSupportDirectory()).path}/files');
    await dir.create(recursive: true);
    final existing = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.uri.pathSegments.last.startsWith('${id}_'));
    if (existing.isNotEmpty) return existing.first;

    final doc = _db.collection('files').doc(id);
    final meta = (await doc.get()).data();
    if (meta == null) throw StateError('missing');
    final total = (meta['chunks'] as num).toInt();
    final builder = BytesBuilder(copy: false);
    for (var i = 0; i < total; i++) {
      final c = await doc.collection('chunks').doc('$i').get();
      builder.add((c.data()!['data'] as Blob).bytes);
      onProgress?.call((i + 1) / total);
    }
    final name = _safe(fileName ?? meta['name'] as String? ?? 'file');
    final out = File('${dir.path}/${id}_$name');
    await out.writeAsBytes(builder.takeBytes(), flush: true);
    return out;
  }

  /// Downloads any https file (e.g. an APK link) with progress.
  static Future<File> downloadUrl(String url, String fileName,
      {void Function(double)? onProgress}) async {
    final dir =
        Directory('${(await getApplicationSupportDirectory()).path}/files');
    await dir.create(recursive: true);
    final out = File('${dir.path}/${_safe(fileName)}');
    final client = HttpClient();
    try {
      final res = await (await client.getUrl(Uri.parse(url))).close();
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      final total = res.contentLength;
      var got = 0;
      final sink = out.openWrite();
      await for (final chunk in res) {
        sink.add(chunk);
        got += chunk.length;
        if (total > 0) onProgress?.call(got / total);
      }
      await sink.close();
      return out;
    } finally {
      client.close();
    }
  }

  /// Gets an attachment onto the phone once (database chunks or a web
  /// link) and reuses the saved copy afterwards.
  static Future<File> fetchFile(String url, String fileName,
      {void Function(double)? onProgress}) async {
    if (isFirestoreFile(url)) {
      return downloadFirestoreFile(url,
          fileName: fileName, onProgress: onProgress);
    }
    var h = 0x811c9dc5; // FNV-1a, stable between app runs
    for (final c in url.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    final key = h.toRadixString(16);
    final dir =
        Directory('${(await getApplicationSupportDirectory()).path}/files');
    final cached = File('${dir.path}/${_safe('w${key}_$fileName')}');
    if (await cached.exists() && await cached.length() > 0) return cached;
    return downloadUrl(url, 'w${key}_$fileName', onProgress: onProgress);
  }

  /// Lets the user save a copy where they like (Downloads by default).
  /// Returns false if they cancelled.
  static Future<bool> saveCopy(String fileName, Uint8List bytes) async {
    final path = await FilePicker.saveFile(
        dialogTitle: fileName, fileName: fileName, bytes: bytes);
    return path != null;
  }

  /// Opens a downloaded file with the phone's viewer (PDF reader, Word, gallery…).
  static Future<bool> openLocal(File f) async =>
      (await OpenFilex.open(f.path)).type == ResultType.done;
}
