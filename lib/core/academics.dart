/// Levels, departments and classes used by the admission and fee forms.
typedef Opt = ({String bn, String en});

const List<Opt> kLevels = [
  (bn: 'উচ্চ মাধ্যমিক', en: 'HSC'),
  (bn: 'ডিগ্রি (পাস)', en: 'Degree (Pass)'),
  (bn: 'অনার্স', en: 'Honours'),
  (bn: 'মাস্টার্স', en: 'Masters'),
];

const Map<int, List<Opt>> kDepartments = {
  0: [
    (bn: 'বিজ্ঞান', en: 'Science'),
    (bn: 'মানবিক', en: 'Humanities'),
    (bn: 'ব্যবসায় শিক্ষা', en: 'Business Studies'),
  ],
  1: [
    (bn: 'বিএ', en: 'BA'),
    (bn: 'বিএসএস', en: 'BSS'),
    (bn: 'বিবিএস', en: 'BBS'),
    (bn: 'বিএসসি', en: 'BSc'),
  ],
  2: [
    (bn: 'বাংলা', en: 'Bangla'),
    (bn: 'রাষ্ট্রবিজ্ঞান', en: 'Political Science'),
    (bn: 'হিসাববিজ্ঞান', en: 'Accounting'),
  ],
  3: [
    (bn: 'বাংলা', en: 'Bangla'),
    (bn: 'রাষ্ট্রবিজ্ঞান', en: 'Political Science'),
    (bn: 'হিসাববিজ্ঞান', en: 'Accounting'),
  ],
};

const Map<int, List<Opt>> kClasses = {
  0: [
    (bn: 'একাদশ শ্রেণি', en: 'Class XI'),
    (bn: 'দ্বাদশ শ্রেণি', en: 'Class XII')
  ],
  1: [
    (bn: '১ম বর্ষ', en: '1st year'),
    (bn: '২য় বর্ষ', en: '2nd year'),
    (bn: '৩য় বর্ষ', en: '3rd year'),
  ],
  2: [
    (bn: '১ম বর্ষ', en: '1st year'),
    (bn: '২য় বর্ষ', en: '2nd year'),
    (bn: '৩য় বর্ষ', en: '3rd year'),
    (bn: '৪র্থ বর্ষ', en: '4th year'),
  ],
  3: [
    (bn: 'প্রিলিমিনারি', en: 'Preliminary'),
    (bn: 'শেষ পর্ব', en: 'Final'),
  ],
};

List<String> sessionList() {
  final y = DateTime.now().year;
  return [for (var s = y; s >= y - 8; s--) '${s - 1}-$s'];
}

/// The exam whose result is asked for, by level.
Opt previousExam(int level) => switch (level) {
      0 => (bn: 'এসএসসি', en: 'SSC'),
      3 => (bn: 'স্নাতক', en: 'Graduation'),
      _ => (bn: 'এইচএসসি', en: 'HSC'),
    };

List<String> passYears() {
  final y = DateTime.now().year;
  return [for (var s = y; s >= y - 10; s--) '$s'];
}
