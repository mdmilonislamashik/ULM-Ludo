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
