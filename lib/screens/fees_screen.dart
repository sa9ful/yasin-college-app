import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../core/app_colors.dart';
import '../core/language.dart';
import '../models/notice.dart';

/// One fee item in Firestore `fees`. Managed by the accountant.
class Fee {
  const Fee({
    required this.id,
    required this.titleBn,
    required this.titleEn,
    required this.amount,
    required this.category,
    this.noteBn = '',
  });

  final String id;
  final String titleBn;
  final String titleEn;
  final String amount;
  final NoticeCategory category;
  final String noteBn;

  factory Fee.fromMap(String id, Map<String, dynamic> m) => Fee(
        id: id,
        titleBn: m['titleBn'] as String? ?? '',
        titleEn: m['titleEn'] as String? ?? '',
        amount: m['amount'] as String? ?? '',
        category: NoticeCategory.fromName(m['category'] as String?),
        noteBn: m['noteBn'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'titleBn': titleBn,
        'titleEn': titleEn,
        'amount': amount,
        'category': category.name,
        'noteBn': noteBn,
        'updatedAt': FieldValue.serverTimestamp(),
      };
}

CollectionReference<Map<String, dynamic>> get _fees =>
    FirebaseFirestore.instance.collection('fees');

/// Fee information grouped by section. Accountant/Super Admin can edit.
class FeesScreen extends StatelessWidget {
  const FeesScreen({super.key, this.editable = false});

  final bool editable;

  @override
  Widget build(BuildContext context) {
    final bn = context.isBn;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('ফি তথ্য', 'Fees'))),
      floatingActionButton: editable
          ? FloatingActionButton.extended(
              onPressed: () => _edit(context, null),
              icon: const Icon(Icons.add_rounded),
              label: Text(context.tr('নতুন ফি', 'Add fee')),
            )
          : null,
      body: !AuthService.firebaseReady
          ? Center(
              child: Text(context.tr(
                  'ইন্টারনেট সংযোগ প্রয়োজন', 'Internet connection needed')))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _fees.snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final fees = snap.data!.docs
                    .map((d) => Fee.fromMap(d.id, d.data()))
                    .toList();
                if (fees.isEmpty) {
                  return Center(
                    child: Text(
                      context.tr('ফি-এর তথ্য শীঘ্রই যোগ করা হবে',
                          'Fee information will be added soon'),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: [
                    for (final c in NoticeCategory.values)
                      if (fees.any((f) => f.category == c)) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                          child: Text(bn ? c.bn : c.en,
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark)),
                        ),
                        for (final f in fees.where((f) => f.category == c))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                title: Text(
                                    bn || f.titleEn.isEmpty
                                        ? f.titleBn
                                        : f.titleEn,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                subtitle:
                                    f.noteBn.isEmpty ? null : Text(f.noteBn),
                                trailing: Text(
                                  '৳ ${bn ? toBnDigits(f.amount) : f.amount}',
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary),
                                ),
                                onTap:
                                    editable ? () => _edit(context, f) : null,
                              ),
                            ),
                          ),
                      ],
                  ],
                );
              },
            ),
    );
  }

  Future<void> _edit(BuildContext context, Fee? fee) async {
    final titleBn = TextEditingController(text: fee?.titleBn);
    final titleEn = TextEditingController(text: fee?.titleEn);
    final amount = TextEditingController(text: fee?.amount);
    final note = TextEditingController(text: fee?.noteBn);
    var category = fee?.category ?? NoticeCategory.intermediate;
    final bn = context.isBn;
    final messenger = ScaffoldMessenger.of(context);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(fee == null
              ? (bn ? 'নতুন ফি' : 'New fee')
              : (bn ? 'ফি সম্পাদনা' : 'Edit fee')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<NoticeCategory>(
                value: category,
                decoration:
                    InputDecoration(labelText: bn ? 'বিভাগ' : 'Section'),
                items: [
                  for (final c in NoticeCategory.values)
                    DropdownMenuItem(value: c, child: Text(bn ? c.bn : c.en)),
                ],
                onChanged: (c) => setLocal(() => category = c ?? category),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: titleBn,
                  decoration: InputDecoration(
                      labelText:
                          bn ? 'ফি-এর নাম (বাংলা)' : 'Fee name (Bangla)')),
              const SizedBox(height: 10),
              TextField(
                  controller: titleEn,
                  decoration: InputDecoration(
                      labelText:
                          bn ? 'ফি-এর নাম (ইংরেজি)' : 'Fee name (English)')),
              const SizedBox(height: 10),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: bn ? 'টাকার পরিমাণ' : 'Amount (Tk)'),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: note,
                  decoration: InputDecoration(
                      labelText: bn ? 'মন্তব্য (ঐচ্ছিক)' : 'Note (optional)')),
            ]),
          ),
          actions: [
            if (fee != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'delete'),
                child: Text(bn ? 'মুছুন' : 'Delete',
                    style: const TextStyle(color: AppColors.newBadge)),
              ),
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(bn ? 'বাতিল' : 'Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, 'save'),
                child: Text(bn ? 'সংরক্ষণ' : 'Save')),
          ],
        ),
      ),
    );
    try {
      if (result == 'delete' && fee != null) await _fees.doc(fee.id).delete();
      if (result == 'save' && titleBn.text.trim().isNotEmpty) {
        await _fees.doc(fee?.id).set(Fee(
              id: '',
              titleBn: titleBn.text.trim(),
              titleEn: titleEn.text.trim(),
              amount: amount.text.trim(),
              category: category,
              noteBn: note.text.trim(),
            ).toMap());
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorText(e, bn))));
    }
  }
}
