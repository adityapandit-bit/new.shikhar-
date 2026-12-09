import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shikhar/features/shared/brand_mark.dart';

void main() {
  testWidgets('SHIKHAR brand mark renders', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: BrandMark())),
      ),
    );
    expect(find.text('SHIKHAR'), findsOneWidget);
    expect(find.text('LEARN · PRACTICE · RISE'), findsOneWidget);
  });
}
