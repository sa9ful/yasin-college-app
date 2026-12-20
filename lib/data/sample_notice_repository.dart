import '../models/notice.dart';
import 'notice_repository.dart';

/// Demo notices shown until Firestore is connected.
class SampleNoticeRepository implements NoticeRepository {
  SampleNoticeRepository({DateTime? now}) : _now = now ?? DateTime.now();

  final DateTime _now;

  DateTime _daysAgo(int d) => _now.subtract(Duration(days: d));

  late final List<Notice> _notices = [
    Notice(
      id: 's1',
      pinned: true,
      category: NoticeCategory.intermediate,
      publishedAt: _daysAgo(1),
      titleBn: 'একাদশ শ্রেণির বার্ষিক পরীক্ষা ২০২৬ এর সময়সূচি',
      titleEn: 'Class XI Annual Examination 2026 Schedule',
      bodyBn:
          'এতদ্বারা একাদশ শ্রেণির সকল শিক্ষার্থীদের জানানো যাচ্ছে যে, বার্ষিক পরীক্ষা ২০২৬ আগামী মাসের প্রথম সপ্তাহ থেকে শুরু হবে। বিস্তারিত সময়সূচি সংযুক্ত PDF-এ দেওয়া হলো। পরীক্ষার আগে সকল বকেয়া ফি পরিশোধ করতে হবে।',
      bodyEn:
          'All Class XI students are informed that the Annual Examination 2026 will begin in the first week of next month. The detailed routine is attached. All dues must be cleared before the exam.',
      attachments: const [
        NoticeAttachment(
            name: 'পরীক্ষার রুটিন.pdf', url: '', type: AttachmentType.pdf),
      ],
    ),
    Notice(
      id: 's2',
      pinned: true,
      category: NoticeCategory.honours,
      publishedAt: _daysAgo(2),
      titleBn: 'অনার্স ১ম বর্ষ ভর্তি: চূড়ান্ত তারিখ ও প্রয়োজনীয় কাগজপত্র',
      titleEn: 'Honours 1st Year Admission: Deadline and Required Documents',
      bodyBn:
          'জাতীয় বিশ্ববিদ্যালয়ের অধীনে অনার্স ১ম বর্ষে ভর্তির জন্য নির্বাচিত শিক্ষার্থীদের নির্ধারিত সময়ের মধ্যে কলেজ অফিসে প্রয়োজনীয় কাগজপত্রসহ উপস্থিত হয়ে ভর্তি সম্পন্ন করতে হবে। প্রয়োজনীয় কাগজ: এসএসসি ও এইচএসসি মার্কশিটের সত্যায়িত কপি, ২ কপি পাসপোর্ট সাইজ ছবি, অনলাইন আবেদন ফরমের কপি।',
      bodyEn:
          'Students selected for Honours 1st Year under the National University must complete admission at the college office within the deadline with: attested copies of SSC and HSC mark sheets, 2 passport size photos and a copy of the online application form.',
    ),
    Notice(
      id: 's3',
      category: NoticeCategory.degree,
      publishedAt: _daysAgo(3),
      titleBn: 'ডিগ্রি (পাস) ২য় বর্ষ ফরম পূরণ বিজ্ঞপ্তি',
      titleEn: 'Degree (Pass) 2nd Year Form Fill-up Notice',
      bodyBn:
          'ডিগ্রি (পাস) ২য় বর্ষ পরীক্ষার ফরম পূরণ কার্যক্রম শুরু হয়েছে। শিক্ষার্থীদের নির্ধারিত ফি জমা দিয়ে কলেজ অফিস থেকে ফরম পূরণ সম্পন্ন করার জন্য বলা হলো।',
      bodyEn:
          'Form fill-up for the Degree (Pass) 2nd Year examination has started. Students are asked to pay the fee and complete the form at the college office.',
      attachments: const [
        NoticeAttachment(
            name: 'ফি তালিকা.jpg', url: '', type: AttachmentType.image),
      ],
    ),
    Notice(
      id: 's4',
      category: NoticeCategory.intermediate,
      publishedAt: _daysAgo(5),
      titleBn: 'এইচএসসি পরীক্ষার্থীদের প্রবেশপত্র বিতরণ',
      titleEn: 'Distribution of HSC Admit Cards',
      bodyBn:
          'এইচএসসি পরীক্ষার্থীদের প্রবেশপত্র কলেজের প্রশাসনিক ভবন থেকে বিতরণ করা হবে। নিজ নিজ রেজিস্ট্রেশন কার্ড সাথে আনতে হবে।',
      bodyEn:
          'HSC examinees will receive admit cards from the administrative building. Please bring your registration card.',
    ),
    Notice(
      id: 's5',
      category: NoticeCategory.honours,
      publishedAt: _daysAgo(9),
      titleBn: 'অনার্স ২য় বর্ষ ইনকোর্স পরীক্ষার ফলাফল প্রকাশ',
      titleEn: 'Honours 2nd Year In-course Results Published',
      bodyBn:
          'বাংলা, রাষ্ট্রবিজ্ঞান ও হিসাববিজ্ঞান বিভাগের অনার্স ২য় বর্ষ ইনকোর্স পরীক্ষার ফলাফল নিজ নিজ বিভাগের নোটিশ বোর্ডে প্রকাশ করা হয়েছে।',
      bodyEn:
          'Honours 2nd Year in-course results of the Bangla, Political Science and Accounting departments have been posted on the department notice boards.',
    ),
    Notice(
      id: 's6',
      category: NoticeCategory.degree,
      publishedAt: _daysAgo(14),
      titleBn: 'ডিগ্রি ১ম বর্ষের ক্লাস শুরুর বিজ্ঞপ্তি',
      titleEn: 'Degree 1st Year Classes Begin',
      bodyBn:
          'ডিগ্রি (পাস) ১ম বর্ষের নিয়মিত ক্লাস আগামী রবিবার থেকে শুরু হবে। ক্লাস রুটিন কলেজ নোটিশ বোর্ডে টানানো আছে।',
      bodyEn:
          'Regular classes for Degree (Pass) 1st Year start next Sunday. The class routine is on the college notice board.',
    ),
    Notice(
      id: 's7',
      category: NoticeCategory.intermediate,
      publishedAt: _daysAgo(20),
      titleBn: 'বিজয় দিবস উদযাপন উপলক্ষে কলেজ বন্ধ',
      titleEn: 'College Closed for Victory Day',
      bodyBn:
          'মহান বিজয় দিবস উপলক্ষে কলেজের সকল কার্যক্রম বন্ধ থাকবে। দিবসটি যথাযোগ্য মর্যাদায় পালনের জন্য কলেজ প্রাঙ্গণে অনুষ্ঠানের আয়োজন করা হয়েছে।',
      bodyEn:
          'All college activities will remain closed on Victory Day. A programme will be held on campus to observe the day.',
    ),
  ];

  @override
  Stream<List<Notice>> watchNotices() => Stream.value(sortNotices(_notices));
}
