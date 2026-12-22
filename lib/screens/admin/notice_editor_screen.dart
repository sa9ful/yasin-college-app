import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../auth/auth_service.dart';
import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/repositories.dart';
import '../../data/storage_service.dart';
import '../../models/app_user.dart';
import '../../models/notice.dart';

/// Create or edit a notice, with file attachments from the gallery or
/// the file manager (images, PDF, Word, Excel, PowerPoint).
class NoticeEditorScreen extends StatefulWidget {
  const NoticeEditorScreen(
      {super.key,
      required this.user,
      this.notice,
      this.initialKind = NoticeKind.notice});

  final AppUser user;
  final NoticeKind initialKind;
  final Notice? notice;

  @override
  State<NoticeEditorScreen> createState() => _NoticeEditorScreenState();
}

class _PendingFile {
  _PendingFile(this.file);
  final PlatformFile file;
  double progress = 0;
}

class _NoticeEditorScreenState extends State<NoticeEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final _titleBn = TextEditingController(text: widget.notice?.titleBn);
  late final _titleEn = TextEditingController(text: widget.notice?.titleEn);
  late final _bodyBn = TextEditingController(text: widget.notice?.bodyBn);
  late final _bodyEn = TextEditingController(text: widget.notice?.bodyEn);
  late NoticeCategory _category =
      widget.notice?.category ?? widget.user.role.noticeCategories.first;
  late NoticeKind _kind = widget.notice?.kind ?? widget.initialKind;
  late bool _pinned = widget.notice?.pinned ?? false;
  late bool _keep = widget.notice?.keepForever ?? false;
  late DateTime _date = widget.notice?.publishedAt ?? DateTime.now();
  late final List<NoticeAttachment> _attachments = [
    ...?widget.notice?.attachments
  ];
  final List<_PendingFile> _pending = [];
  late final String _id = widget.notice?.id ?? noticeRepository.newId();
  bool _saving = false;
  FileBackend _backend = FileBackend.firestore;

  @override
  void initState() {
    super.initState();
    StorageService.currentBackend().then((b) {
      if (mounted) setState(() => _backend = b);
    });
  }

  bool get _isNew => widget.notice == null;

  @override
  void dispose() {
    for (final c in [_titleBn, _titleEn, _bodyBn, _bodyEn]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick({required bool gallery}) async {
    final files = await StorageService.pickNoticeFiles(fromGallery: gallery);
    if (!mounted) return;
    final max = StorageService.maxBytesFor(_backend);
    final mb = max ~/ (1024 * 1024);
    if (files.any((f) => f.size > max)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(
              '${toBnDigits('$mb')} MB-এর বড় ফাইল দেওয়া যাবে না',
              'Files over $mb MB are not allowed'))));
    }
    setState(() => _pending
        .addAll(files.where((f) => f.size <= max).map(_PendingFile.new)));
  }

  Future<void> _addLink() async {
    final name = TextEditingController();
    final url = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('লিংক যোগ করুন', 'Add a link')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: name,
              decoration:
                  InputDecoration(labelText: context.tr('নাম', 'Name'))),
          const SizedBox(height: 10),
          TextField(
            controller: url,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: 'https://…'),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('বাতিল', 'Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.tr('যোগ করুন', 'Add'))),
        ],
      ),
    );
    if (ok == true && url.text.trim().startsWith('http')) {
      setState(() => _attachments.add(NoticeAttachment(
            name: name.text.trim().isEmpty ? url.text.trim() : name.text.trim(),
            url: url.text.trim(),
            type: AttachmentType.link,
          )));
    }
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) {
      setState(() =>
          _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute));
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final bn = context.isBn;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    try {
      for (final p in [..._pending]) {
        final a = await StorageService.uploadNoticeFile(_id, p.file,
            backend: _backend,
            onProgress: (v) => mounted ? setState(() => p.progress = v) : null);
        setState(() {
          _attachments.add(a);
          _pending.remove(p);
        });
      }
      await noticeRepository.save(
          Notice(
            id: _id,
            titleBn: _titleBn.text.trim(),
            titleEn: _titleEn.text.trim(),
            bodyBn: _bodyBn.text.trim(),
            bodyEn: _bodyEn.text.trim(),
            category: _category,
            kind: _kind,
            publishedAt: _date,
            pinned: _pinned,
            keepForever: _keep,
            attachments: _attachments,
            createdBy: widget.notice?.createdBy.isNotEmpty == true
                ? widget.notice!.createdBy
                : widget.user.uid,
            createdByName: widget.notice?.createdByName.isNotEmpty == true
                ? widget.notice!.createdByName
                : widget.user.name,
          ),
          isNew: _isNew);
      messenger.showSnackBar(SnackBar(
          content: Text(bn ? 'নোটিশ প্রকাশ হয়েছে' : 'Notice published')));
      nav.pop();
    } catch (e) {
      final text = '$e'.contains('storage') ||
              '$e'.contains('object-not-found') ||
              '$e'.contains('unauthorized')
          ? (bn
              ? 'ফাইল আপলোড করা যায়নি। ফাইল রাখার সুবিধা এখনো চালু হয়নি বা ইন্টারনেট নেই।'
              : 'Could not upload the file. File storage is not enabled yet or there is no internet.')
          : authErrorText(e, bn);
      messenger.showSnackBar(SnackBar(content: Text(text)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('নোটিশ মুছে ফেলবেন?', 'Delete this notice?')),
        content: Text(context.tr(
            'এটি আর ফিরিয়ে আনা যাবে না।', 'This cannot be undone.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('না', 'No'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.newBadge),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('মুছে ফেলুন', 'Delete')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final bn = context.isBn;
    try {
      await noticeRepository.delete(_id);
      nav.pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorText(e, bn))));
    }
  }

  IconData _icon(AttachmentType t) => switch (t) {
        AttachmentType.pdf => Icons.picture_as_pdf_rounded,
        AttachmentType.image => Icons.image_rounded,
        AttachmentType.document => Icons.description_rounded,
        AttachmentType.link => Icons.link_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final categories = widget.user.role.noticeCategories;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew
            ? context.tr('নতুন নোটিশ', 'New notice')
            : context.tr('নোটিশ সম্পাদনা', 'Edit notice')),
        actions: [
          if (!_isNew)
            IconButton(
              tooltip: context.tr('মুছুন', 'Delete'),
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.newBadge),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.4, color: Colors.white))
                : const Icon(Icons.send_rounded),
            label: Text(context.tr('প্রকাশ করুন', 'Publish'),
                style: const TextStyle(fontSize: 17)),
          ),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(context.tr('বিভাগ', 'Section'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final c in categories)
                  ChoiceChip(
                    label: Text(context.tr(c.bn, c.en)),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(context.tr('ধরন', 'Type'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final k in NoticeKind.values)
                  ChoiceChip(
                    label: Text(context.tr(k.bn, k.en)),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _titleBn,
              decoration: InputDecoration(
                  labelText:
                      context.tr('শিরোনাম (বাংলা) *', 'Title (Bangla) *')),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? context.tr('শিরোনাম লিখুন', 'Enter a title')
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleEn,
              decoration: InputDecoration(
                  labelText: context.tr(
                      'শিরোনাম (ইংরেজি, ঐচ্ছিক)', 'Title (English, optional)')),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bodyBn,
              minLines: 4,
              maxLines: 12,
              decoration: InputDecoration(
                labelText: context.tr('বিস্তারিত (বাংলা)', 'Details (Bangla)'),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bodyEn,
              minLines: 3,
              maxLines: 12,
              decoration: InputDecoration(
                labelText: context.tr('বিস্তারিত (ইংরেজি, ঐচ্ছিক)',
                    'Details (English, optional)'),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_rounded,
                  color: AppColors.primary),
              title: Text(context.tr('তারিখ', 'Date')),
              subtitle: Text(formatDate(_date, context.lang)),
              trailing: const Icon(Icons.edit_calendar_rounded),
              onTap: _pickDate,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary:
                  const Icon(Icons.push_pin_rounded, color: AppColors.pinned),
              title: Text(context.tr('উপরে পিন করে রাখুন', 'Pin to top')),
              value: _pinned,
              onChanged: (v) => setState(() => _pinned = v),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(context.tr('স্থায়ী রাখুন', 'Keep permanently')),
              subtitle: Text(context.tr(
                  'টিক না দিলে ২ বছর পর নোটিশ ও ফাইল নিজে থেকে মুছে যাবে',
                  'If unticked, the notice and its files are removed after 2 years')),
              value: _keep,
              onChanged: (v) => setState(() => _keep = v ?? false),
            ),
            const Divider(height: 24),
            Text(
                context.tr('সংযুক্তি (ছবি, PDF, Word ইত্যাদি)',
                    'Attachments (image, PDF, Word…)'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                onPressed: _saving ? null : () => _pick(gallery: true),
                icon: const Icon(Icons.photo_library_rounded),
                label: Text(context.tr('গ্যালারি', 'Gallery')),
              ),
              OutlinedButton.icon(
                onPressed: _saving ? null : () => _pick(gallery: false),
                icon: const Icon(Icons.folder_open_rounded),
                label: Text(context.tr('ফাইল ম্যানেজার', 'Files')),
              ),
              OutlinedButton.icon(
                onPressed: _saving ? null : _addLink,
                icon: const Icon(Icons.add_link_rounded),
                label: Text(context.tr('লিংক', 'Link')),
              ),
            ]),
            const SizedBox(height: 8),
            for (final a in _attachments)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(_icon(a.type), color: AppColors.primary),
                title:
                    Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _saving
                      ? null
                      : () => setState(() => _attachments.remove(a)),
                ),
              ),
            for (final p in _pending)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: SizedBox(
                  width: 28,
                  height: 28,
                  child: _saving
                      ? CircularProgressIndicator(
                          value: p.progress == 0 ? null : p.progress,
                          strokeWidth: 3)
                      : Icon(_icon(attachmentTypeFor(p.file.name)),
                          color: AppColors.primaryLight),
                ),
                title: Text(p.file.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(_saving
                    ? context.tr('আপলোড হচ্ছে…', 'Uploading…')
                    : '${(p.file.size / 1024 / 1024).toStringAsFixed(1)} MB'),
                trailing: _saving
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _pending.remove(p)),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
