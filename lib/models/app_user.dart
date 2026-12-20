import 'notice.dart';

/// Staff roles. Stored in Firestore `users/{uid}.role` by [name].
enum UserRole {
  superAdmin('সুপার অ্যাডমিন', 'Super Admin'),
  accountant('হিসাবরক্ষক', 'Accountant'),
  intermediateTeacher(
      'ইন্টারমিডিয়েট দায়িত্বপ্রাপ্ত শিক্ষক', 'Intermediate In-charge'),
  honoursTeacher('অনার্স দায়িত্বপ্রাপ্ত শিক্ষক', 'Honours In-charge'),
  degreeTeacher('ডিগ্রি দায়িত্বপ্রাপ্ত শিক্ষক', 'Degree In-charge');

  const UserRole(this.bn, this.en);
  final String bn;
  final String en;

  static UserRole? fromName(String? name) {
    for (final r in UserRole.values) {
      if (r.name == name) return r;
    }
    return null;
  }

  /// Notice categories this role may post to and edit.
  /// Must match `canPost` in firestore.rules.
  List<NoticeCategory> get noticeCategories => switch (this) {
        UserRole.superAdmin || UserRole.accountant => NoticeCategory.values,
        UserRole.intermediateTeacher => const [NoticeCategory.intermediate],
        UserRole.honoursTeacher => const [NoticeCategory.honours],
        UserRole.degreeTeacher => const [NoticeCategory.degree],
      };

  bool get canManageUsers => this == UserRole.superAdmin;
  bool get canManageFees =>
      this == UserRole.superAdmin || this == UserRole.accountant;
  bool get canPublishUpdate => this == UserRole.superAdmin;
}

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.active = true,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final bool active;

  /// Can this user edit [notice]? Accountants edit only their own;
  /// in-charge teachers manage every notice in their category.
  bool canEdit(Notice notice) {
    if (!active || !role.noticeCategories.contains(notice.category)) {
      return false;
    }
    if (role == UserRole.accountant) return notice.createdBy == uid;
    return true;
  }

  static AppUser? fromMap(String uid, Map<String, dynamic>? map) {
    if (map == null) return null;
    final role = UserRole.fromName(map['role'] as String?);
    if (role == null) return null;
    return AppUser(
      uid: uid,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      role: role,
      active: map['active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'role': role.name,
        'active': active,
      };
}
