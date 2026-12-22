import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/language.dart';
import '../../data/admission_service.dart';
import '../admission/admission_form_doc.dart';

/// Super Admin / Accountant: online admission applications.
class AdmissionsAdminScreen extends StatefulWidget {
  const AdmissionsAdminScreen({super.key});

  @override
  State<AdmissionsAdminScreen> createState() => _AdmissionsAdminScreenState();
}

class _AdmissionsAdminScreenState extends State<AdmissionsAdminScreen> {
  String _status = 'pending';
  late Future<List<Admission>> _f = AdmissionService.list(_status);
  String _q = '';

  void _reload() => setState(() => _f = AdmissionService.list(_status));

  Future<void> _set(Admission a, String s) async {
    try {
      await AdmissionService.setStatus(a.id, s);
      _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('হয়নি, আবার চেষ্টা করুন')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('ভর্তি আবেদন'),
          actions: [
            IconButton(
                onPressed: _reload, icon: const Icon(Icons.refresh_rounded))
          ],
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'pending', label: Text('যাচাই বাকি')),
                ButtonSegment(value: 'accepted', label: Text('গৃহীত')),
                ButtonSegment(value: 'rejected', label: Text('বাতিল')),
              ],
              selected: {_status},
              onSelectionChanged: (v) {
                _status = v.first;
                _reload();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: 'রোল, নাম বা মোবাইল দিয়ে খুঁজুন',
                isDense: true,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (v) => setState(() => _q = v.trim().toUpperCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Admission>>(
              future: _f,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return const Center(child: Text('আনা যায়নি'));
                }
                final list = snap.data!
                    .where((a) =>
                        _q.isEmpty ||
                        [
                          a.s('admissionRoll'),
                          a.s('nameBn'),
                          a.s('nameEn'),
                          a.s('mobile')
                        ].any((x) => x.toUpperCase().contains(_q)))
                    .toList();
                if (list.isEmpty) {
                  return const Center(
                      child: Text('কিছু নেই',
                          style: TextStyle(color: AppColors.textSecondary)));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length + 1,
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6, left: 4),
                        child: Text(
                            'মোট ${formatNumber(list.length, AppLang.bn)}টি আবেদন',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      );
                    }
                    final a = list[i - 1];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 8, 4),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.s('nameBn'),
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(
                                  'রোল ${a.s('admissionRoll')} · ${toBnDigits(a.s('mobile'))}\n'
                                  '${a.s('levelBn')}, ${a.s('department')}, ${a.s('className')}, ${toBnDigits(a.s('session'))}\n'
                                  '${a.s('prevExam')} জিপিএ ${toBnDigits(a.s('gpa'))}${a.s('quota') == 'নেই' ? '' : ' · কোটা: ${a.s('quota')}'}',
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      height: 1.4)),
                              Row(children: [
                                TextButton.icon(
                                  onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              AdmissionFormDoc(admission: a))),
                                  icon: const Icon(Icons.description_outlined),
                                  label: const Text('ফর্ম'),
                                ),
                                const Spacer(),
                                if (a.status != 'rejected')
                                  TextButton(
                                    onPressed: () => _set(a, 'rejected'),
                                    child: Text('বাতিল',
                                        style: TextStyle(
                                            color: Colors.red.shade700)),
                                  ),
                                if (a.status != 'accepted')
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF169B47)),
                                    onPressed: () => _set(a, 'accepted'),
                                    child: const Text('গ্রহণ'),
                                  ),
                              ]),
                            ]),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      );
}
