import 'package:edge_mj/core/vision/preprocess.dart';
import 'package:edge_mj/pages/scan_widgets.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 掃描框的拖拉測試：框放在可捲動的頁面裡，和真的 App 一樣
void main() {
  late NormalizedRect rect;
  late ScrollController scroll;

  Future<void> pumpFrame(WidgetTester tester, NormalizedRect start, {bool enabled = true}) async {
    rect = start;
    scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => ListView(
            controller: scroll,
            children: [
              SizedBox(
                height: 250,
                child: CropFrame(
                  rect: rect,
                  enabled: enabled,
                  onChanged: (r) => setState(() => rect = r),
                ),
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    ));
  }

  /// 從框內的相對位置（0~1）慢慢拖 [delta] 像素
  Future<void> drag(WidgetTester tester, Offset from, Offset delta,
      {PointerDeviceKind kind = PointerDeviceKind.touch}) async {
    final area = tester.getRect(find.byType(CropFrame));
    final gesture = await tester.startGesture(
      area.topLeft + Offset(from.dx * area.width, from.dy * area.height),
      kind: kind,
    );
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(delta / 10);
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('${kind.name}：四個角都能橫向、直向拖動，頁面不會跟著捲', (tester) async {
      // 畫面 800×250，拖 (80, 50) 等於寬的 0.1、高的 0.2
      await pumpFrame(tester, NormalizedRect.full);
      await drag(tester, const Offset(0.99, 0.97), const Offset(-80, 0), kind: kind);
      expect(rect.right, closeTo(0.9, 0.001));
      await drag(tester, const Offset(0.89, 0.97), const Offset(0, -50), kind: kind);
      expect(rect.bottom, closeTo(0.8, 0.001));
      await drag(tester, const Offset(0.01, 0.03), const Offset(80, 50), kind: kind);
      expect(rect.left, closeTo(0.1, 0.001));
      expect(rect.top, closeTo(0.2, 0.001));
      await drag(tester, const Offset(0.9, 0.2), const Offset(-80, 0), kind: kind);
      expect(rect.right, closeTo(0.8, 0.001));
      await drag(tester, const Offset(0.1, 0.8), const Offset(0, -25), kind: kind);
      expect(rect.bottom, closeTo(0.7, 0.001));
      expect(scroll.offset, 0);
    });
  }

  testWidgets('手指按住框內可以整個移動，大小不變', (tester) async {
    await pumpFrame(tester, const NormalizedRect(0.2, 0.2, 0.6, 0.6));
    await drag(tester, const Offset(0.4, 0.4), const Offset(80, 50));
    expect(rect.left, closeTo(0.3, 0.001));
    expect(rect.top, closeTo(0.4, 0.001));
    expect(rect.right, closeTo(0.7, 0.001));
    expect(rect.bottom, closeTo(0.8, 0.001));
    expect(scroll.offset, 0);
  });

  testWidgets('框很扁時，會抓到離手指最近的角', (tester) async {
    await pumpFrame(tester, const NormalizedRect(0.1, 0.4, 0.9, 0.5)); // 高只有 25 像素
    await drag(tester, const Offset(0.9, 0.5), const Offset(0, 50));
    expect(rect.top, closeTo(0.4, 0.001));
    expect(rect.bottom, closeTo(0.7, 0.001));
  });

  testWidgets('從框外、或框住整張時從中間滑，頁面照常捲動', (tester) async {
    await pumpFrame(tester, const NormalizedRect(0.2, 0.6, 0.8, 0.9));
    await drag(tester, const Offset(0.5, 0.3), const Offset(0, -100));
    expect(scroll.offset, greaterThan(0));
    expect(rect.top, 0.6);

    await pumpFrame(tester, NormalizedRect.full);
    await drag(tester, const Offset(0.5, 0.5), const Offset(0, -100));
    expect(scroll.offset, greaterThan(0));
    expect(rect.isFull, isTrue);
  });

  testWidgets('辨識中（停用）時不能拖框', (tester) async {
    await pumpFrame(tester, NormalizedRect.full, enabled: false);
    await drag(tester, const Offset(0.99, 0.97), const Offset(-80, 0));
    expect(rect.isFull, isTrue);
  });
}
