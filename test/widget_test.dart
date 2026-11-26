import 'package:flutter_test/flutter_test.dart';
import 'package:rahisicore/main.dart';

void main() {
  testWidgets('RahisiCore dashboard loads', (tester) async {
    await tester.pumpWidget(const RahisiCoreApp());

    expect(find.text('RahisiCore'), findsOneWidget);
    expect(find.text('Welcome to RahisiCore'), findsOneWidget);
    expect(find.text('General Business'), findsOneWidget);
  });
}
