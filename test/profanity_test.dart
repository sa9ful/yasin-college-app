import 'package:flutter_test/flutter_test.dart';
import 'package:yasin_college/data/suggestion_service.dart';

void main() {
  test('rude words are blocked, normal text passes', () {
    expect(ProfanityFilter.isRude('তুই একটা খানকি'), isTrue);
    expect(ProfanityFilter.isRude('this is shit'), isTrue);
    expect(ProfanityFilter.isRude('Fuck!!'), isTrue);
    expect(ProfanityFilter.isRude('নোটিশে পিডিএফ বড় করে দেখার ব্যবস্থা চাই'), isFalse);
    expect(ProfanityFilter.isRude('Please add a dark mode, ball sports news'), isFalse);
  });
}
