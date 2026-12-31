import 'package:flutter/material.dart';
import 'package:flutter_hbb/desktop/widgets/approved_phones.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads phones and pairing time', () {
    final list = ApprovedPhoneList.parse(
        '{"phones":[{"key":"k","code":"AAAA-BBBB-CCCC-DDDD","name":"Pixel","added":1}],"pairing_until":61000}');
    expect(list.phones.single.name, 'Pixel');
    expect(list.secondsLeft(DateTime.fromMillisecondsSinceEpoch(1000)), 60);
    expect(list.secondsLeft(DateTime.fromMillisecondsSinceEpoch(99000)), 0);
  });
  test('a broken list shows nobody', () {
    expect(ApprovedPhoneList.parse('{oops').phones, isEmpty);
    expect(ApprovedPhoneList.parse('[]').phones, isEmpty);
  });
  testWidgets('panel offers approval', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: ApprovedPhones())));
    expect(find.text('Approve a phone'), findsOneWidget);
  });
}
