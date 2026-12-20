# সরকারী ইয়াছিন কলেজ, ফরিদপুর — মোবাইল অ্যাপ

Govt. Yasin College, Faridpur (EIIN 108795, স্থাপিত ১৯৬৮) এর জন্য Flutter অ্যাপ।

## যা আছে
- **অ্যানিমেটেড স্প্ল্যাশ স্ক্রিন**: লোগো ফুটে ওঠে, নাম ভেসে ওঠে, তারপর ড্যাশবোর্ড খোলে।
- **ড্যাশবোর্ড**: লোগো, কলেজের নাম, EN/বাং ভাষা বদল, ১২টি আইকনের গ্রিড, সর্বশেষ নোটিশ।
- **নোটিশ বোর্ড** (মূল ফিচার): সব / ইন্টারমিডিয়েট / অনার্স / ডিগ্রি ট্যাব, সার্চ,
  "নতুন" ব্যাজ (৭ দিনের মধ্যে), পিন করা নোটিশ উপরে, PDF/ছবি সংযুক্তি।
- **কলেজ পরিচিতি**: ইতিহাস, EIIN, জাতীয় বিশ্ববিদ্যালয় কোড, শিক্ষা কার্যক্রম।
- **যোগাযোগ**: ঠিকানা, ফোন (এক চাপে কল), ম্যাপ।
- **গুরুত্বপূর্ণ লিংক**: একাদশ ভর্তি, NU ভর্তি ও ফলাফল, শিক্ষা বোর্ড ইত্যাদি।
- থিম: হালকা প্রিমিয়াম নীল। ফন্ট: বাংলা **কালপুরুষ**, ইংরেজি **Carlito**
  (Calibri-র মাপে হুবহু মিল রেখে তৈরি ফ্রি ফন্ট; Calibri নিজে Microsoft-এর, অ্যাপে দেওয়ার অনুমতি নেই)।

## APK ডাউনলোড
প্রতিটি পরিবর্তনে GitHub Actions নিজে থেকে APK বানায়:
**Actions** ট্যাব → সর্বশেষ "Build APK" → নিচে **yasin-college-apk** ডাউনলোড।

## কোড কাঠামো
```
lib/
  core/        থিম, রং, ভাষা, কলেজের তথ্য (college_info.dart), লিংক
  models/      Notice মডেল (Firestore ফিল্ডের সাথে মিল রেখে)
  data/        NoticeRepository ইন্টারফেস + নমুনা ডেটা; repositories.dart এক লাইনে উৎস বদল
  screens/     splash, home, notices, notice_detail, about, contact, links
  widgets/     নোটিশ কার্ড, আইকন টাইল, ভাষা টগল
```

## Firebase Firestore (পরের ধাপ)
নোটিশ `notices` কালেকশনে থাকবে; প্রতিটি ডকুমেন্টের ফিল্ড:
`titleBn, titleEn, bodyBn, bodyEn, category (intermediate|honours|degree),
publishedAt (timestamp), pinned (bool), attachments [{name, url, type: pdf|image|link}]`।
`FirestoreNoticeRepository` লিখে `lib/data/repositories.dart`-এ বসালেই অ্যাপ আসল নোটিশ দেখাবে।

## ডেভেলপারদের জন্য
```
flutter pub get
flutter test
flutter run
flutter test test_screens   # স্ক্রিনশট build/screens/ এ তৈরি হয়
```
