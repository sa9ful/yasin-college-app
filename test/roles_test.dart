import 'package:flutter_test/flutter_test.dart';
import 'package:yasin_college/models/app_user.dart';
import 'package:yasin_college/models/notice.dart';

Notice _n(NoticeCategory c, {String by = 'x'}) => Notice(
      id: '1',
      titleBn: 'ক',
      titleEn: '',
      bodyBn: '',
      bodyEn: '',
      category: c,
      publishedAt: DateTime(2026),
      createdBy: by,
    );

AppUser _u(UserRole r, {bool active = true}) =>
    AppUser(uid: 'me', name: 'n', email: 'e@x', role: r, active: active);

void main() {
  test('each in-charge teacher edits only their own section', () {
    expect(_u(UserRole.honoursTeacher).canEdit(_n(NoticeCategory.honours)),
        isTrue);
    expect(_u(UserRole.honoursTeacher).canEdit(_n(NoticeCategory.degree)),
        isFalse);
    expect(
        _u(UserRole.intermediateTeacher)
            .canEdit(_n(NoticeCategory.intermediate)),
        isTrue);
    expect(_u(UserRole.degreeTeacher).canEdit(_n(NoticeCategory.intermediate)),
        isFalse);
  });

  test('super admin edits everything, accountant only their own', () {
    for (final c in NoticeCategory.values) {
      expect(_u(UserRole.superAdmin).canEdit(_n(c)), isTrue);
    }
    expect(_u(UserRole.accountant).canEdit(_n(NoticeCategory.degree, by: 'me')),
        isTrue);
    expect(
        _u(UserRole.accountant).canEdit(_n(NoticeCategory.degree, by: 'other')),
        isFalse);
  });

  test('disabled accounts cannot edit', () {
    expect(
        _u(UserRole.superAdmin, active: false)
            .canEdit(_n(NoticeCategory.honours)),
        isFalse);
  });

  test('file types are detected from the name', () {
    expect(attachmentTypeFor('routine.PDF'), AttachmentType.pdf);
    expect(attachmentTypeFor('photo.jpg'), AttachmentType.image);
    expect(attachmentTypeFor('letter.docx'), AttachmentType.document);
  });
}
