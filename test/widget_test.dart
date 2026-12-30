import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:online_ludo/main.dart';

void main() {
  testWidgets('3D cover opens the existing home screen', (tester) async {
    tester.view.physicalSize = const Size(941, 424);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());

    expect(find.text('ULM LUDO'), findsOneWidget);
    expect(find.text('খেলা শুরু করুন'), findsOneWidget);
    expect(find.text('আপনার নাম'), findsNothing);

    await tester.tap(find.text('খেলা শুরু করুন'));
    await tester.pumpAndSettle();

    expect(find.text('ULM Ludo Online'), findsOneWidget);
    expect(find.text('গেম লবি'), findsNothing);
    expect(find.text('আপনার পছন্দের মোড বেছে নিয়ে খেলা শুরু করুন।'), findsNothing);
    expect(find.text('কম্পিউটার'), findsOneWidget);
    expect(find.text('এক ফোনে'), findsOneWidget);
    expect(find.text('অনলাইন'), findsOneWidget);
    expect(find.text('আপনার নাম'), findsOneWidget);
  });

  testWidgets('feature hub opens from the compact menu after entering', (tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('খেলা শুরু করুন'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('মেনু খুলুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('গেম ফিচার'));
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
