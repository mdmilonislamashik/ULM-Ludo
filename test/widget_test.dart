import 'package:flutter_test/flutter_test.dart';
import 'package:online_ludo/main.dart';

void main() {
  testWidgets('home screen shows room creation and join controls', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('ONLINE LUDO'), findsOneWidget);
    expect(find.text('নতুন রুম তৈরি করুন'), findsOneWidget);
    expect(find.text('রুম কোড দিয়ে যোগ দিন'), findsOneWidget);
    expect(find.text('আপনার নাম'), findsOneWidget);
  });
}
