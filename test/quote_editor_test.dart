import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:untitled2/widgets/fx.dart';
import 'package:untitled2/widgets/quote_editor_sheet.dart';

/// ปุ่มเปิดหน้าแก้ไข แล้วเก็บผลลัพธ์ไว้ให้เทสต์ตรวจ
Future<List<String>? Function()> _pumpOpener(WidgetTester tester, List<String> initial) async {
  List<String>? result;
  var closed = false;
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () async {
            result = await showQuoteEditor(context, initial);
            closed = true;
          },
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return () {
    expect(closed, isTrue, reason: 'editor should be closed');
    return result;
  };
}

void main() {
  testWidgets('add, edit and delete quotes then save', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final getResult = await _pumpOpener(tester, ['คำเดิม 1', 'คำเดิม 2']);

    // เพิ่มคำใหม่ (ขึ้นเป็นอันดับแรก)
    await tester.enterText(find.byType(TextField), 'สู้ ๆ นะ');
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('สู้ ๆ นะ'), findsOneWidget);

    // แก้ไขคำเดิม 1
    await tester.tap(find.text('คำเดิม 1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'คำที่แก้แล้ว');
    await tester.tap(find.text('บันทึก').last);
    await tester.pumpAndSettle();
    expect(find.text('คำที่แก้แล้ว'), findsOneWidget);

    // ปัดซ้ายลบคำเดิม 2
    await tester.drag(find.text('คำเดิม 2'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('คำเดิม 2'), findsNothing);

    await tester.tap(find.text('บันทึก'));
    await tester.pumpAndSettle();
    expect(getResult(), ['สู้ ๆ นะ', 'คำที่แก้แล้ว']);
  });

  testWidgets('closing without saving returns null', (tester) async {
    final getResult = await _pumpOpener(tester, ['a']);
    await tester.tapAt(const Offset(10, 10)); // แตะนอกหน้าต่าง
    await tester.pumpAndSettle();
    expect(getResult(), isNull);
  });

  test('QuoteStore falls back to defaults and persists edits', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await QuoteStore.load(), motivationalQuotes);

    await QuoteStore.save(['ของฉันเอง']);
    expect(await QuoteStore.load(), ['ของฉันเอง']);

    // ลบหมดก็ต้องจำว่าว่าง ไม่เด้งกลับเป็นชุดเริ่มต้น
    await QuoteStore.save([]);
    expect(await QuoteStore.load(), isEmpty);
  });
}
