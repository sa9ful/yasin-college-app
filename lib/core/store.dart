/// Which build this is. The Google Play build is made with
/// `--flavor play --dart-define=STORE=play`; the link-shared APK with
/// `--flavor sideload`.
const bool kPlayStore = String.fromEnvironment('STORE') == 'play';

const String kPackageName = 'bd.gov.yasincollege.yasin_college';
const String kPlayStoreUrl =
    'https://play.google.com/store/apps/details?id=$kPackageName';
