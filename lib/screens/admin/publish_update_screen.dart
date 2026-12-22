import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../auth/auth_service.dart';
import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/storage_service.dart';
import '../../models/notice.dart';
import '../../data/update_service.dart';

/// Super Admin: publish a new APK so every phone sees "Update now".
class PublishUpdateScreen extends StatefulWidget {
  const PublishUpdateScreen({super.key});

  @override
  State<PublishUpdateScreen> createState() => _PublishUpdateScreenState();
}

class _PublishUpdateScreenState extends State<PublishUpdateScreen> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _notes = TextEditingController();
  final _url = TextEditingController();
  PlatformFile? _apk;
  double _progress = 0;
  bool _busy = false;
  String _installed = '';

  @override
  void initState() {
    super.initState();
    UpdateService.installedVersion().then((v) {
      if (!mounted) return;
      setState(() {
        _installed = '${v.name} (${v.code})';
        _code.text = '${v.code + 1}';
      });
    }).catchError((_) {});
  }

  Future<void> _pickApk() async {
    final r = await FilePicker.pickFiles(
        type: FileType.custom, allowedExtensions: ['apk']);
    if (r != null && r.files.isNotEmpty) setState(() => _apk = r.files.first);
  }

  Future<void> _publish() async {
    final bn = context.isBn;
    final messenger = ScaffoldMessenger.of(context);
    final code = int.tryParse(_code.text.trim());
    if (code == null ||
        (_apk == null && !_url.text.trim().startsWith('http'))) {
      messenger.showSnackBar(SnackBar(
          content: Text(bn
              ? 'সংস্করণ নম্বর আর APK ফাইল বা লিংক দিন'
              : 'Enter version code and an APK file or link')));
      return;
    }
    setState(() => _busy = true);
    try {
      final url = _apk != null
          ? await StorageService.uploadApk(_apk!, code,
              backend: await StorageService.currentBackend(),
              onProgress: (v) => mounted ? setState(() => _progress = v) : null)
          : _url.text.trim();
      final old = await UpdateService.current();
      await UpdateService.publish(AppRelease(
        versionCode: code,
        versionName: _name.text.trim().isEmpty ? '$code' : _name.text.trim(),
        apkUrl: url,
        notesBn: _notes.text.trim(),
      ));
      // The previous APK is no longer needed: free its space.
      if (old != null && old.apkUrl != url) {
        await StorageService.deleteFiles([
          NoticeAttachment(
              name: 'old.apk', url: old.apkUrl, type: AttachmentType.document)
        ]);
      }
      messenger.showSnackBar(SnackBar(
          content: Text(bn ? 'আপডেট প্রকাশ হয়েছে' : 'Update published')));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorText(e, bn))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(context.tr('অ্যাপ আপডেট প্রকাশ', 'Publish app update'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_installed.isNotEmpty)
            Text(
                context.tr('এই ফোনের সংস্করণ: $_installed',
                    'Installed here: $_installed'),
                style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: context.tr(
                  'নতুন সংস্করণ নম্বর (versionCode)', 'New version code'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: InputDecoration(
                labelText: context.tr(
                    'সংস্করণের নাম, যেমন 1.2.0', 'Version name, e.g. 1.2.0')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(
                labelText:
                    context.tr('কী কী নতুন (ঐচ্ছিক)', "What's new (optional)")),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickApk,
            icon: const Icon(Icons.android_rounded),
            label: Text(_apk?.name ??
                context.tr('APK ফাইল বেছে নিন', 'Choose APK file')),
          ),
          const SizedBox(height: 8),
          Center(child: Text(context.tr('অথবা', 'or'))),
          const SizedBox(height: 8),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
                labelText: context.tr('APK-এর সরাসরি লিংক', 'Direct APK link')),
          ),
          const SizedBox(height: 20),
          if (_busy && _apk != null) ...[
            LinearProgressIndicator(value: _progress == 0 ? null : _progress),
            const SizedBox(height: 12),
          ],
          FilledButton.icon(
            onPressed: _busy ? null : _publish,
            icon: const Icon(Icons.publish_rounded),
            label: Text(context.tr('প্রকাশ করুন', 'Publish')),
          ),
        ],
      ),
    );
  }
}
