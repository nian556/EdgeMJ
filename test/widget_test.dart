import 'package:edge_mj/core/mahjong/mahjong.dart';
import 'package:edge_mj/main.dart';
import 'package:edge_mj/pages/common_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 開啟 App 並切換到「手動輸入」分頁
Future<void> openManualTab(WidgetTester tester) async {
  await tester.pumpWidget(const EdgeMjApp());
  await tester.tap(find.text('手動輸入'));
  await tester.pump();
}

/// 輸入手牌並按下計算
Future<void> enterHand(WidgetTester tester, String hand) async {
  await tester.enterText(find.byKey(const Key('handInput')), hand);
  await tester.tap(find.text('計算聽牌'));
  await tester.pump();
}

/// 聽牌結果區顯示的牌名
List<String> shownWaits(WidgetTester tester) => tester
    .widgetList<TileFace>(find.descendant(
        of: find.byKey(const Key('manualResult')), matching: find.byType(TileFace)))
    .map((t) => t.tile.displayName)
    .toList();

void main() {
  testWidgets('首頁預設是即時辨識分頁', (tester) async {
    await tester.pumpWidget(const EdgeMjApp());
    expect(find.widgetWithText(AppBar, '即時辨識'), findsOneWidget);
  });

  testWidgets('三個分頁都只能選台灣牌和香港牌，看不到日本牌', (tester) async {
    await tester.pumpWidget(const EdgeMjApp());
    for (final tab in ['即時辨識', '拍照辨識', '手動輸入']) {
      await tester.tap(find.text(tab).last);
      await tester.pump();
      expect(find.text('台灣牌'), findsOneWidget, reason: tab);
      expect(find.text('香港牌'), findsOneWidget, reason: tab);
      expect(find.text('日本牌', skipOffstage: false), findsNothing, reason: tab);
    }
  });

  testWidgets('預設是台灣牌，並顯示預設 16 張手牌的聽牌結果', (tester) async {
    await openManualTab(tester);
    expect(find.textContaining('台灣牌：手牌 16 張'), findsOneWidget);
    final waits = HandAnalyzer(MahjongRules.taiwan)
        .waitingTilesWithPatterns(parseTiles('1112345678999m123p'));
    expect(find.text('聽 ${waits.length} 種牌'), findsOneWidget);
    expect(shownWaits(tester), [for (final t in waits.keys) t.displayName]);
    expect(shownWaits(tester).first, '一萬');
  });

  testWidgets('輸入新手牌後按下按鈕會重新計算', (tester) async {
    await openManualTab(tester);
    await enterHand(tester, '23m456p789s111z22z');
    expect(find.text('聽 2 種牌'), findsOneWidget);
    expect(shownWaits(tester), ['一萬', '四萬']);
  });

  testWidgets('切換到香港牌後，七對子會被算進聽牌', (tester) async {
    await openManualTab(tester);
    await enterHand(tester, '1122m3344p5566s7z');
    expect(find.text('沒有聽牌'), findsOneWidget); // 台灣牌不算七對子

    await tester.tap(find.text('香港牌'));
    await tester.pump();
    expect(shownWaits(tester), ['白']);
    expect(find.text('七對子'), findsOneWidget);
  });

  testWidgets('香港牌輸入 16 張會顯示錯誤', (tester) async {
    await openManualTab(tester);
    await tester.tap(find.text('香港牌'));
    await tester.pump();
    await enterHand(tester, '1112345678999m123p');
    expect(find.textContaining('香港牌手牌最多 13 張'), findsOneWidget);
  });

  testWidgets('格式錯誤時顯示提醒，不顯示舊的聽牌結果', (tester) async {
    await openManualTab(tester);
    await enterHand(tester, '123x');
    expect(find.textContaining('格式錯誤'), findsOneWidget);
    expect(find.byKey(const Key('manualResult')), findsNothing);
  });

  testWidgets('手機寬度下 16 張手牌剛好排兩排', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openManualTab(tester);
    final rows = <double>{
      for (final e in find
          .descendant(of: find.byType(HandSection), matching: find.byType(TileFace))
          .evaluate())
        tester.getTopLeft(find.byWidget(e.widget)).dy,
    };
    expect(rows.length, 2);
  });
}
