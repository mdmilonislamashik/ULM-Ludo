import 'package:flutter_test/flutter_test.dart';
import 'package:online_ludo/main.dart';

void main() {
  testWidgets('home screen shows computer mode and online room controls', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('ULM LUDO'), findsOneWidget);
    expect(find.text('কম্পিউটারের সঙ্গে খেলুন'), findsNWidgets(2));
    expect(find.text('নতুন রুম তৈরি করুন'), findsOneWidget);
    expect(find.text('রুম কোড দিয়ে যোগ দিন'), findsOneWidget);
    expect(find.text('আপনার নাম'), findsOneWidget);
    expect(find.text('অনলাইন মাল্টিপ্লেয়ার'), findsOneWidget);
  });
}
