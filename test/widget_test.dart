import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rahisicore/main.dart';

void main() {
  testWidgets('RahisiCore starts with session-aware startup', (tester) async {
    await tester.pumpWidget(const RahisiCoreApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(AppStartup), findsOneWidget);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.title, 'RahisiCore');
  });
}
