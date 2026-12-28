import 'package:flutter_test/flutter_test.dart';
import 'package:online_ludo/main.dart';

void main() {
  testWidgets('home screen switches between computer and online modes', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('ULM LUDO'), findsOneWidget);
    expect(find.text('কম্পিউটার / AI'), findsOneWidget);
    expect(find.text('কম্পিউটারের সঙ্গে খেলুন'), findsNWidgets(2));
    expect(find.text('আপনার নাম'), findsOneWidget);

    await tester.ensureVisible(find.text('মানুষ / অনলাইন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('মানুষ / অনলাইন'));
    await tester.pumpAndSettle();

    expect(find.text('নতুন রুম তৈরি করুন'), findsOneWidget);
    expect(find.text('রুম কোড দিয়ে যোগ দিন'), findsOneWidget);
    expect(find.text('অনলাইন মাল্টিপ্লেয়ার'), findsOneWidget);
    expect(find.text('কম্পিউটারের সঙ্গে খেলুন'), findsNothing);
  });
}


testWidgets('feature hub opens category and individual feature pages', (tester) async {
  await tester.pumpWidget(const MyApp());

  await tester.ensureVisible(find.text('সব গেম ফিচার ও আলাদা পেজ দেখুন'));
  await tester.tap(find.text('সব গেম ফিচার ও আলাদা পেজ দেখুন'));
  await tester.pumpAndSettle();

  expect(find.text('ULM LUDO • ফিচারসমূহ'), findsOneWidget);
  expect(find.text('মূল লুডু ইঞ্জিন'), findsOneWidget);

  await tester.tap(find.text('মূল লুডু ইঞ্জিন'));
  await tester.pumpAndSettle();
  expect(find.text('পাশা রোল'), findsOneWidget);

  await tester.tap(find.text('পাশা রোল'));
  await tester.pumpAndSettle();
  expect(find.text('ফিচার বিস্তারিত'), findsOneWidget);
  expect(find.text('পাশা রোল'), findsOneWidget);
});
