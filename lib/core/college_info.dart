/// All college facts in one place, so they are easy to correct.
///
/// Sources (public education directories, Dec 2026):
/// EIIN 108795 and founding date from eduportalbd / sohopathi,
/// National University college code and honours subjects from
/// honoursadmission.com. Please verify with the college office.
class CollegeInfo {
  CollegeInfo._();

  static const nameBn = 'সরকারী ইয়াছিন কলেজ, ফরিদপুর';
  static const nameEn = 'Govt. Yasin College, Faridpur';
  static const shortNameBn = 'সরকারী ইয়াছিন কলেজ';
  static const shortNameEn = 'Govt. Yasin College';

  static const establishedYear = 1968;
  static const establishedDateBn = '১ আগস্ট ১৯৬৮';
  static const establishedDateEn = '1 August 1968';

  static const eiin = '108795';
  static const nuCollegeCode = '6003';

  static const addressBn = 'ফরিদপুর সদর, ফরিদপুর-৭৮০০, বাংলাদেশ';
  static const addressEn = 'Faridpur Sadar, Faridpur-7800, Bangladesh';

  static const phoneOffice = '01309108795';
  static const phoneAlt = '01715105035';

  /// No official website was found yet. Put it here when available.
  static const String? website = null;

  static const mapsUrl =
      'https://www.google.com/maps/search/?api=1&query=Govt.+Yasin+College+Faridpur';

  static const honoursSubjectsBn = ['বাংলা', 'রাষ্ট্রবিজ্ঞান', 'হিসাববিজ্ঞান'];
  static const honoursSubjectsEn = [
    'Bangla',
    'Political Science',
    'Accounting'
  ];

  static const degreeProgramsBn = ['বিএ (পাস)', 'বিএসএস (পাস)', 'বিবিএস (পাস)'];
  static const degreeProgramsEn = ['BA (Pass)', 'BSS (Pass)', 'BBS (Pass)'];

  /// Intermediate groups with seats (2023-24, Dhaka Board).
  static const hscGroups = [
    (bn: 'বিজ্ঞান', en: 'Science', seats: 570),
    (bn: 'মানবিক', en: 'Humanities', seats: 870),
    (bn: 'ব্যবসায় শিক্ষা', en: 'Business Studies', seats: 520),
  ];

  static const historyBn =
      'সরকারী ইয়াছিন কলেজ ফরিদপুর জেলা শহরের একটি ঐতিহ্যবাহী উচ্চশিক্ষা প্রতিষ্ঠান। '
      '১৯৬৮ সালের ১ আগস্ট কলেজটির শিক্ষা কার্যক্রম শুরু হয়। পরবর্তীতে কলেজটি সরকারি করা হয়। '
      'বর্তমানে এখানে ঢাকা শিক্ষা বোর্ডের অধীনে উচ্চ মাধ্যমিক (বিজ্ঞান, মানবিক ও ব্যবসায় শিক্ষা) '
      'এবং জাতীয় বিশ্ববিদ্যালয়ের অধীনে স্নাতক (পাস) ও স্নাতক (সম্মান) কোর্স চালু রয়েছে। '
      'কলেজের লোগোতে খোলা বই, জ্বলন্ত মোমবাতি, খেলাধুলা, সংগীত ও বিজ্ঞানের প্রতীক '
      'জ্ঞান, সংস্কৃতি ও সুস্থ জীবনের প্রতি কলেজের অঙ্গীকার তুলে ধরে।';

  static const historyEn =
      'Govt. Yasin College is a long-standing institution of higher education in '
      'Faridpur town. Classes began on 1 August 1968, and the college was later '
      'nationalised. Today it offers Higher Secondary (Science, Humanities and '
      'Business Studies) under the Dhaka Education Board, and Degree (Pass) and '
      'Honours courses under the National University. The open book, lit candle, '
      'sports, music and science symbols on its logo reflect its commitment to '
      'knowledge, culture and a healthy life.';
}
