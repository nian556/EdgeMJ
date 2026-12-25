/// 三個分頁共用的外觀元件：頁面排版、規則切換、牌面、聽牌結果、提醒。
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/mahjong/mahjong.dart';
import '../theme.dart';
import 'wait_text.dart';

/// 頁面排版：上半部淡粉底（規則切換、照片），下半部是圓角白色區塊（結果、按鈕）
class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.title,
    this.trailing,
    required this.top,
    this.photo,
    required this.children,
  });

  final String title;

  /// 標題右邊的小字
  final String? trailing;

  /// 照片上方的內容
  final List<Widget> top;

  /// 照片（左右貼齊，不留邊）
  final Widget? photo;

  /// 白色區塊裡的內容
  final List<Widget> children;

  /// 電腦視窗很寬時，內容置中、不要拉太開
  static Widget _limit(Widget child) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child),
      );

  static Widget _padded(List<Widget> children) => _limit(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (trailing != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(trailing!,
                    style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ColoredBox(
            color: AppColors.background,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _padded([const SizedBox(height: 4), ...top, const SizedBox(height: 12)]),
                if (photo != null) _limit(photo!),
                // 白色區塊的圓角上緣。不蓋住照片，否則會擋到掃描框下方的把手
                Container(
                  height: 22,
                  decoration: const BoxDecoration(
                    color: AppColors.sheet,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                  ),
                ),
              ],
            ),
          ),
          _padded([...children, const SizedBox(height: 24)]),
        ],
      ),
    );
  }
}

/// 規則切換：台灣牌 / 香港牌
class RulesSwitch extends StatelessWidget {
  const RulesSwitch({super.key, required this.value, required this.onChanged});

  final MahjongRules value;
  final ValueChanged<MahjongRules> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration:
          BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          for (final r in MahjongRules.presets)
            Expanded(
              child: Semantics(
                button: true,
                selected: r == value,
                child: Material(
                  color: r == value ? AppColors.sheet : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: r == value ? null : () => onChanged(r),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Text(
                        r.name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: r == value ? AppColors.ink : AppColors.muted,
                          fontWeight: r == value ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 牌的外框：白色牌面、底部粉色邊，像立著的麻將牌
class _TileShell extends StatelessWidget {
  const _TileShell({
    required this.width,
    required this.height,
    required this.semanticLabel,
    required this.child,
    this.color = Colors.white,
    this.onTap,
  });

  final double width;
  final double height;
  final String semanticLabel;
  final Color color;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
              color: AppColors.tileEdge, borderRadius: BorderRadius.circular(7)),
          child: Padding(
            padding: EdgeInsets.only(bottom: height > 50 ? 7 : 5),
            child: Material(
              color: color,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
                side: const BorderSide(color: AppColors.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: child)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 一張牌：數牌分兩行（五／萬），字牌只有一個大字
class TileFace extends StatelessWidget {
  const TileFace(
    this.tile, {
    super.key,
    this.width = 40,
    this.height = 46,
    this.uncertain = false,
    this.onTap,
  });

  final Tile tile;
  final double width;
  final double height;

  /// true = 辨識比較沒把握，牌面顯示黃色
  final bool uncertain;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final big = height > 50 ? 21.0 : 16.0;
    TextStyle style(double size) => TextStyle(
        fontSize: size, height: 1.15, color: AppColors.ink, fontWeight: FontWeight.w600);
    final name = tile.displayName;

    return _TileShell(
      width: width,
      height: height,
      semanticLabel: uncertain ? '$name，需要確認' : name,
      color: uncertain ? AppColors.uncertain : Colors.white,
      onTap: onTap,
      child: tile.isHonor
          ? Text(name, style: style(big * 1.25))
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name.substring(0, 1), style: style(big)),
                Text(tile.suit.label, style: style(big * 0.8)),
              ],
            ),
    );
  }
}

/// 把牌排成一排排；[columns] 是手機寬度時一排幾張，螢幕更寬會自動多排
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.columns, required this.maxTileWidth, required this.builder});

  final int columns;
  final double maxTileWidth;
  final List<Widget> Function(double tileWidth) builder;

  static const double _gap = 5;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      // 無條件捨去到小數一位，避免誤差害最後一張被擠到下一排
      final fit = (constraints.maxWidth - _gap * (columns - 1)) / columns;
      final width = math.min(maxTileWidth, (fit * 10).floorToDouble() / 10);
      return Wrap(spacing: _gap, runSpacing: _gap, children: builder(width));
    });
  }
}

/// 認到的手牌：標題、牌、花牌、黃色牌的說明
class HandSection extends StatelessWidget {
  const HandSection({
    super.key,
    this.title = '認到的手牌',
    required this.tiles,
    this.uncertain = const [],
    this.flowers = const [],
    this.onTapTile,
    this.onAdd,
  });

  final String title;
  final List<Tile> tiles;

  /// 和 [tiles] 對應；空的代表全部都有把握
  final List<bool> uncertain;
  final List<String> flowers;

  /// 點某張牌（可修改時才給）
  final ValueChanged<int>? onTapTile;

  /// 補一張牌（可修改時才給）
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    const note = TextStyle(fontSize: 13, color: AppColors.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('$title（${tiles.length} 張）',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            if (onTapTile != null) const Text('點一下可修改', style: note),
          ],
        ),
        const SizedBox(height: 8),
        _TileGrid(
          columns: 8,
          maxTileWidth: 48,
          builder: (width) => [
            for (var i = 0; i < tiles.length; i++)
              TileFace(
                tiles[i],
                width: width,
                uncertain: i < uncertain.length && uncertain[i],
                onTap: onTapTile == null ? null : () => onTapTile!(i),
              ),
            if (onAdd != null)
              _TileShell(
                width: width,
                height: 46,
                semanticLabel: '補一張牌',
                onTap: onAdd,
                child: const Icon(Icons.add, size: 20, color: AppColors.accent),
              ),
          ],
        ),
        if (uncertain.contains(true)) ...[
          const SizedBox(height: 8),
          const Text('黃色的牌比較沒把握，請確認一下', style: note),
        ],
        if (flowers.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('花牌（不算進手牌）：${flowers.join(' ')}'),
        ],
      ],
    );
  }
}

/// 聽牌結果：「聽 N 種牌」加上一張張大牌；特殊牌型（七對子等）寫在牌下面
class WaitResult extends StatelessWidget {
  const WaitResult({super.key, required this.tiles, required this.rules});

  final List<Tile> tiles;
  final MahjongRules rules;

  @override
  Widget build(BuildContext context) {
    final Map<Tile, Set<WinPattern>> waits;
    try {
      waits = HandAnalyzer(rules).waitingTilesWithPatterns(tiles);
    } on ArgumentError catch (e) {
      return Text('${e.message}'); // 張數不對等問題
    }
    const heading = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
    if (waits.isEmpty) return const Text('沒有聽牌', style: heading);

    return Semantics(
      label: describeWaits(waits), // 給螢幕報讀用的一句話
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('聽 ${waits.length} 種牌', style: heading),
          const SizedBox(height: 8),
          _TileGrid(
            columns: 6,
            maxTileWidth: 60,
            builder: (width) => [
              for (final MapEntry(key: tile, value: patterns) in waits.entries)
                SizedBox(
                  width: width,
                  child: Column(
                    children: [
                      TileFace(tile, width: width, height: 58),
                      for (final p in patterns)
                        if (p != WinPattern.standard)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(p.label,
                                style:
                                    const TextStyle(fontSize: 13, color: AppColors.muted)),
                          ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 提醒卡片：[isWarning] 為 true 是蜜桃橘（相公、錯誤），false 是淡粉（一般說明）
class NoticeCard extends StatelessWidget {
  const NoticeCard(this.text, {super.key, required this.icon, this.isWarning = false});

  final String text;
  final IconData icon;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final color = isWarning ? AppColors.onWarning : AppColors.ink;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isWarning ? AppColors.warning : AppColors.soft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: color))),
        ],
      ),
    );
  }
}
