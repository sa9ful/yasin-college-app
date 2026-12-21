# Firebase ব্যবস্থা (প্রজেক্ট: yasin-college)

## যা চালু আছে (ফ্রি Spark প্ল্যান)
- **Firestore** (মুম্বাই, asia-south1): নোটিশ, ব্যবহারকারী, ফি, ফাইল
- **Authentication**: ইমেইল ও পাসওয়ার্ড
- নিরাপত্তা নিয়ম: `firestore.rules` (Firebase কনসোলে প্রকাশ করা আছে)

## ভূমিকা (Role)
| ভূমিকা | কী করতে পারেন |
|---|---|
| সুপার অ্যাডমিন | সব নোটিশ, ব্যবহারকারী যোগ/বন্ধ, ফি, ফাইল স্টোরেজ সুইচ, অ্যাপ আপডেট প্রকাশ |
| হিসাবরক্ষক | ফি তথ্য, সব বিভাগে নোটিশ (শুধু নিজের লেখা নোটিশ সম্পাদনা) |
| ইন্টারমিডিয়েট/অনার্স/ডিগ্রি দায়িত্বপ্রাপ্ত শিক্ষক | নিজের বিভাগের নোটিশ লেখা, সম্পাদনা, মুছে ফেলা |

প্রথমবার অ্যাপে "স্টাফ লগইন" → "প্রথমবার সেটআপ" দিয়ে সুপার অ্যাডমিন তৈরি হয়। এটা একবারই করা যায়।

## কম রিড/রাইট
- নোটিশ ফোনে জমা থাকে। অ্যাপ খুললে শুধু `config/meta` (১টি রিড) দেখে কিছু বদলেছে কিনা।
- বদলালে শুধু নতুন/বদলানো নোটিশগুলো আনা হয়। মুছে ফেলা নোটিশ `deleted: true` হয়।
- একই স্ক্রিন বারবার খুললে ২ মিনিটের মধ্যে আবার চেক হয় না; নিচে টেনে রিফ্রেশ করা যায়।
- ফাইল একবার নামালে ফোনে থেকে যায়, পরে খুলতে কোনো রিড লাগে না।
- আপডেট চেক শুধু আপডেট বোতাম চাপলে (১টি রিড)।

## ফাইল রাখার জায়গা
- এখন: **ডেটাবেস** (`files/{id}/chunks/{n}`, প্রতি টুকরো ~৭০০ KB, প্রতি ফাইল সর্বোচ্চ ১০ MB)।
- Blaze চালু করলে:
  1. Firebase কনসোল → Upgrade → Blaze (কার্ড যোগ)
  2. Build → Storage → Get started
  3. Storage → Rules-এ `storage.rules` ফাইলের লেখা বসিয়ে Publish
  4. অ্যাপে সুপার অ্যাডমিন → "ফাইল রাখার জায়গা" → Firebase Storage
- আগের ফাইলগুলো যেখানে ছিল সেখান থেকেই খুলবে।

## v1.2 additions
- `notices.kind`: `notice` (default) or a Student Corner list: `classRoutine`, `examRoutine`, `syllabus`, `questions`, `calendar`, `scholarship`, `form`. Same collection and same cheap sync, so no extra reads.
- `stats/app.installs`: each phone adds +1 once (1 write per phone, ever). Only the Super Admin can read it. The staff counts use `count()` queries (about 1 read each).
- CV maker works fully on the phone; nothing is stored in Firebase.

## Automatic update publishing (v1.3.1)
- A "release robot" account (role `publisher`, Firestore rules `isPublisher()`) can only write `config/app`, app files and the storage counter.
- `python3 tools/publish_release.py APK CODE NAME [NOTES]` signs in as the robot and publishes; its sign-in file is kept outside the repo (project files, `signing/release-robot.properties`).
- Phones check once on open and every 6 h; if newer, a pop-up asks every 3 minutes.

## Notice notifications (v1.4, Spark plan, no server)
- Saving a NEW notice also writes `lastId`, `lastTitleBn/En`, `lastCategory` to `config/meta`.
- Phones run a WorkManager task about hourly, 7 am to 10 pm, that reads only `config/meta` over REST (1 read) and shows a local notification with the bundled chime (`res/raw/notice_chime.wav`) when `lastId` is new. Opening the app marks it seen.
- Per-device choice of sections: 🔔 button on the dashboard.
- With Blaze later, this can switch to Cloud Functions + FCM for instant delivery.
