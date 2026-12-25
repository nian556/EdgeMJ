/// 拍照辨識頁和即時辨識頁共用的畫面元件：辨識框、掃描框、選牌對話框。
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../core/mahjong/mahjong.dart';
import '../core/vision/preprocess.dart';
import '../core/vision/tile_reading.dart';
import '../core/vision/yolo_decoder.dart';
import '../theme.dart';
import 'common_widgets.dart';

/// 在照片上畫出辨識框與牌名；被過濾掉的框用灰色細線表示
class DetectionPainter extends CustomPainter {
  DetectionPainter(this.detections, this.removed, this.uncertain, this.imageWidth);

  final List<Detection> detections;
  final List<Detection> removed;
  final Set<Detection> uncertain;
  final double imageWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / imageWidth; // 原圖座標 → 畫面座標
    Rect toRect(Detection d) =>
        Rect.fromLTRB(d.left * scale, d.top * scale, d.right * scale, d.bottom * scale);

    // 被過濾掉的框：灰色細線
    final removedPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.grey;
    for (final d in removed) {
      canvas.drawRect(toRect(d), removedPaint);
    }

    // 手牌：淡粉色；需確認的牌：黃色
    for (final d in detections) {
      final color = uncertain.contains(d) ? AppColors.uncertainBox : AppColors.box;
      final rect = toRect(d);
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color,
      );
      final label = TextPainter(
        text: TextSpan(
          text: classDisplayName(d.classId),
          style: TextStyle(
            color: AppColors.ink,
            backgroundColor: color,
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(rect.left, rect.top - label.height));
    }
  }

  @override
  bool shouldRepaint(DetectionPainter old) =>
      old.detections != detections || old.removed != removed;
}

/// 可拖拉的掃描框：拖四個角調整大小，拖框內移動位置。框外會蓋上一層白霧。
class CropFrame extends StatefulWidget {
  const CropFrame({super.key, required this.rect, required this.enabled, required this.onChanged});

  final NormalizedRect rect;
  final bool enabled;
  final ValueChanged<NormalizedRect> onChanged;

  @override
  State<CropFrame> createState() => _CropFrameState();
}

/// 目前拖的是哪裡
enum _DragMode { none, move, topLeft, topRight, bottomLeft, bottomRight }

class _CropFrameState extends State<CropFrame> {
  static const double _handleRadius = 28; // 離角落多近算「抓到角」（畫面像素）
  static const double _minSize = 0.05; // 框最小佔照片的 5%

  _DragMode _mode = _DragMode.none;

  _DragMode _hitTest(Offset p, Size size) {
    final r = widget.rect;
    final corners = {
      _DragMode.topLeft: Offset(r.left * size.width, r.top * size.height),
      _DragMode.topRight: Offset(r.right * size.width, r.top * size.height),
      _DragMode.bottomLeft: Offset(r.left * size.width, r.bottom * size.height),
      _DragMode.bottomRight: Offset(r.right * size.width, r.bottom * size.height),
    };
    // 框很扁時四個角會靠很近，所以挑最近的那個角
    var best = _DragMode.none;
    var bestDistance = _handleRadius;
    for (final MapEntry(key: mode, value: c) in corners.entries) {
      final distance = (c - p).distance;
      if (distance <= bestDistance) {
        best = mode;
        bestDistance = distance;
      }
    }
    if (best != _DragMode.none) return best;
    if (r.isFull) return _DragMode.none; // 框住整張時沒有地方可移動，留給頁面捲動
    final inside = Rect.fromLTRB(r.left * size.width, r.top * size.height,
            r.right * size.width, r.bottom * size.height)
        .contains(p);
    return inside ? _DragMode.move : _DragMode.none;
  }

  void _onDrag(Offset delta, Size size) {
    final dx = delta.dx / size.width;
    final dy = delta.dy / size.height;
    final r = widget.rect;
    var (l, t, rt, b) = (r.left, r.top, r.right, r.bottom);
    switch (_mode) {
      case _DragMode.none:
        return;
      case _DragMode.move:
        // 整個框平移，但不超出照片
        final w = rt - l, h = b - t;
        l = (l + dx).clamp(0.0, 1.0 - w);
        t = (t + dy).clamp(0.0, 1.0 - h);
        rt = l + w;
        b = t + h;
      case _DragMode.topLeft:
        l = (l + dx).clamp(0.0, rt - _minSize);
        t = (t + dy).clamp(0.0, b - _minSize);
      case _DragMode.topRight:
        rt = (rt + dx).clamp(l + _minSize, 1.0);
        t = (t + dy).clamp(0.0, b - _minSize);
      case _DragMode.bottomLeft:
        l = (l + dx).clamp(0.0, rt - _minSize);
        b = (b + dy).clamp(t + _minSize, 1.0);
      case _DragMode.bottomRight:
        rt = (rt + dx).clamp(l + _minSize, 1.0);
        b = (b + dy).clamp(t + _minSize, 1.0);
    }
    widget.onChanged(NormalizedRect(l, t, rt, b));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      return RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          if (widget.enabled)
            _GrabRecognizer: GestureRecognizerFactoryWithHandlers<_GrabRecognizer>(
              _GrabRecognizer.new,
              (g) => g
                ..canGrab = ((p) => _hitTest(p, size) != _DragMode.none)
                ..dragStartBehavior = DragStartBehavior.down
                ..onStart = ((d) => _mode = _hitTest(d.localPosition, size))
                ..onUpdate = ((d) => _onDrag(d.delta, size))
                ..onEnd = ((_) => _mode = _DragMode.none)
                ..onCancel = (() => _mode = _DragMode.none),
            ),
        },
        child: CustomPaint(painter: _CropPainter(widget.rect), size: size),
      );
    });
  }
}

/// 一碰到框就立刻抓住的拖拉手勢。
///
/// 一般的拖拉要等手指移動一段距離才開始，那時已經離開角落，
/// 直向拖拉還會被頁面捲動搶走。沒碰到框時不處理，頁面照常捲動。
class _GrabRecognizer extends PanGestureRecognizer {
  bool Function(Offset position) canGrab = (_) => false;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      canGrab(event.localPosition) && super.isPointerAllowed(event);

  // 觸控板的兩指滑動留給頁面捲動
  @override
  bool isPointerPanZoomAllowed(PointerPanZoomStartEvent event) => false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

/// 畫掃描框：框外蓋白霧、粉紅色邊框、四個角的把手
class _CropPainter extends CustomPainter {
  _CropPainter(this.rect);

  final NormalizedRect rect;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTRB(rect.left * size.width, rect.top * size.height,
        rect.right * size.width, rect.bottom * size.height);

    // 框外蓋上白霧
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(r);
    canvas.drawPath(outside, Paint()..color = Colors.white.withValues(alpha: 0.45));

    canvas.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.frame,
    );
    // 把手：白色圓點加粉紅外圈；貼到照片邊緣時往內縮，才不會被切掉
    const radius = 7.0;
    final fill = Paint()..color = Colors.white;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = AppColors.frame;
    for (final c in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      final center = Offset(
        c.dx.clamp(radius + 2, size.width - radius - 2),
        c.dy.clamp(radius + 2, size.height - radius - 2),
      );
      canvas.drawCircle(center, radius, fill);
      canvas.drawCircle(center, radius, ring);
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.rect.left != rect.left ||
      old.rect.top != rect.top ||
      old.rect.right != rect.right ||
      old.rect.bottom != rect.bottom;
}

/// 選牌對話框：列出 34 種牌，可選「刪除這張」
class TilePickerDialog extends StatelessWidget {
  const TilePickerDialog({super.key, required this.allowDelete});

  final bool allowDelete;

  /// 代表「刪除」的回傳值
  static const Object delete = 'delete';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('改成哪一張？'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 依花色分組：萬、筒、條、字牌
            for (final suit in Suit.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final t in Tile.values.where((t) => t.suit == suit))
                      TileFace(t, onTap: () => Navigator.pop(context, t)),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        if (allowDelete)
          TextButton(
            onPressed: () => Navigator.pop(context, delete),
            child: const Text('刪除這張'),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
      ],
    );
  }
}

/// 照片上方的操作說明小字
class CropHint extends StatelessWidget {
  const CropHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 13, color: AppColors.muted));
}

/// 一排等寬的按鈕
class ButtonRow extends StatelessWidget {
  const ButtonRow(this.buttons, {super.key});

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (i, b) in buttons.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: b),
        ],
      ],
    );
  }
}
