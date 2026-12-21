import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/language.dart';
import '../../widgets/doc_preview.dart';

/// Payment receipt for one student, as a printable A4 page.
class InvoiceDoc extends StatelessWidget {
  const InvoiceDoc({super.key, required this.items, required this.typeBn});
  final List<Map<String, dynamic>> items;
  final String typeBn;

  @override
  Widget build(BuildContext context) {
    final first = items.first;
    String s(Map<String, dynamic> m, String k) => (m[k] as String?) ?? '';
    const method = {'bkash': 'বিকাশ', 'nagad': 'নগদ', 'rocket': 'রকেট'};
    final total =
        items.fold<int>(0, (t, m) => t + ((m['amount'] as num?)?.toInt() ?? 0));
    final no = 'INV-${(first['id'] as String).substring(0, 8).toUpperCase()}';
    return DocPreviewScreen(
      title: context.tr('ইনভয়েস', 'Invoice'),
      fileName: 'Invoice_${s(first, 'roll')}',
      page: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DocLetterhead(title: 'পেমেন্ট রসিদ · $typeBn'),
          Row(children: [
            Text('ইনভয়েস নম্বর: $no',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text('তারিখ: ${formatDate(DateTime.now(), AppLang.bn)}'),
          ]),
          const SizedBox(height: 10),
          DocTable(heading: 'শিক্ষার্থীর তথ্য', rows: [
            ('নাম', s(first, 'name')),
            ('রোল / আইডি', s(first, 'roll')),
            ('মোবাইল', toBnDigits(s(first, 'mobile'))),
            (
              'লেভেল ও বিভাগ',
              '${s(first, 'level')}, ${s(first, 'department')}'
            ),
            (
              'শ্রেণি ও শিক্ষাবর্ষ',
              '${s(first, 'className')}, ${toBnDigits(s(first, 'session'))}'
            ),
          ]),
          Container(
            color: const Color(0xFFE8F0FB),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: const Text('পরিশোধিত ফি',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
          ),
          Table(
            border: TableBorder.all(color: const Color(0xFFCBD3DE), width: 0.7),
            columnWidths: const {
              0: FixedColumnWidth(24),
              2: FixedColumnWidth(70),
              3: FixedColumnWidth(110),
              4: FixedColumnWidth(70),
            },
            children: [
              _row(['ক্রম', 'ফি-এর বিবরণ', 'মাধ্যম', 'TrxID', 'টাকা'],
                  bold: true),
              for (var i = 0; i < items.length; i++)
                _row([
                  toBnDigits('${i + 1}'),
                  '${s(items[i], 'feeBn')}${items[i]['paidAt'] is Timestamp ? '\n${formatDate((items[i]['paidAt'] as Timestamp).toDate(), AppLang.bn)}' : ''}',
                  method[s(items[i], 'method')] ?? s(items[i], 'method'),
                  s(items[i], 'trxId'),
                  '৳ ${formatNumber((items[i]['amount'] as num?) ?? 0, AppLang.bn)}',
                ]),
              _row(['', 'মোট', '', '', '৳ ${formatNumber(total, AppLang.bn)}'],
                  bold: true),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF169B47)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
                '✔ এই পেমেন্টগুলো কলেজের হিসাব শাখা যাচাই করে নিশ্চিত করেছে।',
                style: TextStyle(
                    color: Color(0xFF169B47), fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 50),
          Row(children: [
            const Spacer(),
            SizedBox(
              width: 150,
              child: Column(children: [
                Container(height: 0.8, color: const Color(0xFF5B6472)),
                const SizedBox(height: 4),
                const Text('হিসাবরক্ষক', style: TextStyle(fontSize: 9.5)),
              ]),
            ),
          ]),
        ],
      ),
    );
  }

  TableRow _row(List<String> cells, {bool bold = false}) => TableRow(
        decoration: bold ? const BoxDecoration(color: Color(0xFFF3F6FA)) : null,
        children: [
          for (final c in cells)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(c,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
            ),
        ],
      );
}
