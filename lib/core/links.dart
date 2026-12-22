import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'language.dart';

/// Opens a web page, phone number or map in the right app.
Future<void> openLink(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final failText = context.tr('লিংকটি খোলা যায়নি', 'Could not open the link');
  final ok =
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)
          .catchError((_) => false);
  if (!ok) messenger.showSnackBar(SnackBar(content: Text(failText)));
}

void showComingSoon(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(context.tr(
        'এই সেবাটি শীঘ্রই চালু হবে',
        'This service is coming soon',
      )),
    ));
}

class ImportantLink {
  const ImportantLink(this.bn, this.en, this.url, this.icon);
  final String bn;
  final String en;
  final String url;
  final IconData icon;
}

class LinkGroup {
  const LinkGroup(this.bn, this.en, this.links);
  final String bn;
  final String en;
  final List<ImportantLink> links;
}

const admissionLinks = LinkGroup('ভর্তি', 'Admission', [
  ImportantLink('একাদশ শ্রেণি ভর্তি (অনলাইন)', 'Class XI Admission (Online)',
      'https://xiclassadmission.gov.bd', Icons.school_rounded),
  ImportantLink(
      'জাতীয় বিশ্ববিদ্যালয় ভর্তি (অনার্স/ডিগ্রি)',
      'National University Admission (Honours/Degree)',
      'https://app1.nu.edu.bd',
      Icons.how_to_reg_rounded),
]);

const resultLinks = LinkGroup('ফলাফল', 'Results', [
  ImportantLink('এইচএসসি ফলাফল (শিক্ষা বোর্ড)', 'HSC Result (Education Board)',
      'http://www.educationboardresults.gov.bd', Icons.fact_check_rounded),
  ImportantLink('জাতীয় বিশ্ববিদ্যালয় ফলাফল', 'National University Results',
      'http://results.nu.ac.bd', Icons.grading_rounded),
]);

const authorityLinks =
    LinkGroup('শিক্ষা প্রতিষ্ঠান ও দপ্তর', 'Education Authorities', [
  ImportantLink('জাতীয় বিশ্ববিদ্যালয়', 'National University',
      'https://www.nu.ac.bd', Icons.account_balance_rounded),
  ImportantLink(
      'মাধ্যমিক ও উচ্চ মাধ্যমিক শিক্ষা বোর্ড, ঢাকা',
      'Dhaka Education Board',
      'https://dhakaeducationboard.gov.bd',
      Icons.apartment_rounded),
  ImportantLink(
      'মাধ্যমিক ও উচ্চ শিক্ষা অধিদপ্তর',
      'Directorate of Secondary and Higher Education',
      'https://dshe.gov.bd',
      Icons.policy_rounded),
  ImportantLink('ফরিদপুর জেলা তথ্য বাতায়ন', 'Faridpur District Portal',
      'https://faridpur.gov.bd', Icons.location_city_rounded),
]);

const allLinkGroups = [admissionLinks, resultLinks, authorityLinks];
