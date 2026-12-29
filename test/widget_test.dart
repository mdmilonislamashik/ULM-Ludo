import 'package:flutter_test/flutter_test.dart';
import 'package:online_ludo/main.dart';

void main() {
  testWidgets('home screen switches between local, computer and online modes', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('ULM LUDO'), findsOneWidget);
    expect(find.text('কম্পিউটার'), findsOneWidget);
    expect(find.text('এক ফোনে'), findsOneWidget);
    expect(find.text('অনলাইন'), findsOneWidget);
    expect(find.text('আপনার নাম'), findsOneWidget);

    await tester.ensureVisible(find.text('এক ফোনে'));
    await tester.tap(find.text('এক ফোনে'));
    await tester.pumpAndSettle();

    expect(find.text('একই ফোনে অফলাইন মাল্টিপ্লেয়ার'), findsOneWidget);
    expect(find.text('২–৪ জন মানুষ একই ডিভাইসে পালাক্রমে খেলবেন। ইন্টারনেট লাগবে না।'), findsOneWidget);
    expect(find.text('মোট মানুষ খেলোয়াড়'), findsOneWidget);
    expect(find.text('একই ফোনে খেলা শুরু করুন'), findsOneWidget);

    await tester.ensureVisible(find.text('অনলাইন'));
    await tester.tap(find.text('অনলাইন'));
    await tester.pumpAndSettle();

    expect(find.text('নতুন রুম তৈরি করুন'), findsOneWidget);
    expect(find.text('রুম কোড দিয়ে যোগ দিন'), findsOneWidget);
    expect(find.text('অনলাইন মাল্টিপ্লেয়ার'), findsOneWidget);
    expect(find.text('একই ফোনে খেলা শুরু করুন'), findsNothing);
  });

  testWidgets('feature hub opens category and individual feature pages', (tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.ensureVisible(find.text('সব গেম ফিচার ও আলাদা পেজ দেখুন'));
    await tester.tap(find.text('সব গেম ফিচার ও আলাদা পেজ দেখুন'));
    await tester.pumpAndSettle();

    expect(find.text('প্রতিটি অপশনের জন্য আলাদা পেজ'), findsOneWidget);
    expect(find.text('মূল লুডু ইঞ্জিন'), findsOneWidget);

    await tester.tap(find.text('মূল লুডু ইঞ্জিন'));
    await tester.pumpAndSettle();
    expect(find.text('পাশা রোল'), findsOneWidget);

    await tester.tap(find.text('পাশা রোল'));
    await tester.pumpAndSettle();
    expect(find.text('ফিচার বিস্তারিত'), findsOneWidget);
  });
}
