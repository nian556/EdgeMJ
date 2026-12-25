import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/mahjong/mahjong.dart';
import '../core/vision/hand_filter.dart';
import '../core/vision/preprocess.dart';
import '../core/vision/tile_detector.dart';
import '../core/vision/tile_reading.dart';
import '../theme.dart';
import 'common_widgets.dart';
import 'scan_widgets.dart';

/// 拍照／選相簿 → 拖拉掃描框對準手牌 → 辨識 → 顯示牌型與聽牌。
/// 認錯的牌可以點一下修改，也可以補上沒認到的牌。
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _picker = ImagePicker();
  TileDetector? _detector; // 第一次辨識時才載入模型
  MahjongRules _rules = MahjongRules.presets.first; // 預設：台灣牌

  Uint8List? _imageBytes;
  Size? _imageSize; // 照片寬高（用來決定顯示比例）
  NormalizedRect _crop = NormalizedRect.full; // 掃描框（使用者可拖拉）
  DetectionResult? _result;
  List<String> _warnings = [];
  List<Tile> _tiles = []; // 手牌（可手動修改）
  List<bool> _uncertain = []; // 和 _tiles 對應：true = 需確認（黃色）
  List<String> _flowers = [];
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _detector?.close();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final XFile? file;
    try {
      file = await _picker.pickImage(source: source);
    } catch (e) {
      setState(() => _error = '無法取得照片：$e');
      return;
    }
    if (file == null) return; // 使用者取消

    final bytes = await file.readAsBytes();
    Size size;
    try {
      // 先讀出照片大小，畫面才能用正確比例顯示並讓使用者拖框
      final image = await decodeImageFromList(bytes);
      size = Size(image.width.toDouble(), image.height.toDouble());
      image.dispose();
    } catch (e) {
      setState(() => _error = '無法讀取這張圖片：$e');
      return;
    }
    setState(() {
      _imageBytes = bytes;
      _imageSize = size;
      _crop = NormalizedRect.full;
      _result = null;
      _warnings = [];
      _error = null;
    });
  }

  /// 只辨識掃描框內的部分
  Future<void> _detect() async {
    final bytes = _imageBytes;
    if (bytes == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _detector ??= await TileDetector.load();
      final result = await _detector!.detect(bytes, crop: _crop);
      final reading =
          TileReading.fromDetections(result.detections, uncertainSet: result.uncertain);
      setState(() {
        _result = result;
        _tiles = reading.tiles;
        _uncertain = reading.uncertain;
        _flowers = reading.flowers;
        _warnings = checkHandWarnings(result.detections, handSize: _rules.handSize);
      });
    } catch (e) {
      setState(() => _error = '辨識失敗：$e');
    } finally {
      setState(() => _busy = false);
    }
  }

  /// 點牌 → 選擇要改成哪張（或刪除）；index 為 null 代表新增一張
  Future<void> _editTile(int? index) async {
    final picked = await showDialog<Object>(
      context: context,
      builder: (context) => TilePickerDialog(allowDelete: index != null),
    );
    if (picked == null) return;
    setState(() {
      if (picked is Tile) {
        if (index == null) {
          _tiles = [..._tiles, picked];
          _uncertain = [..._uncertain, false];
        } else {
          _tiles = [..._tiles]..[index] = picked;
          _uncertain = [..._uncertain]..[index] = false; // 使用者確認過了
        }
      } else if (index != null) {
        _tiles = [..._tiles]..removeAt(index); // 刪除
        _uncertain = [..._uncertain]..removeAt(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _imageBytes != null;
    final hasResult = _result != null;

    return PageFrame(
      title: '拍照辨識',
      top: [
        RulesSwitch(
          value: _rules,
          onChanged: (r) => setState(() {
            _rules = r;
            if (_result != null) {
              _warnings = checkHandWarnings(_result!.detections, handSize: _rules.handSize);
            }
          }),
        ),
        if (hasImage) ...[
          const SizedBox(height: 10),
          const CropHint('拖拉粉紅框對準手牌（框外的海底牌、牌尺不會被辨識）'),
        ],
      ],
      photo: hasImage ? _buildImage() : null,
      children: [
        if (!hasImage)
          const NoticeCard('選一張手牌的照片，就會告訴你聽哪些牌。', icon: Icons.photo_outlined),
        if (_error != null) NoticeCard(_error!, icon: Icons.error_outline, isWarning: true),
        if (hasResult) ...[
          for (final w in _warnings) NoticeCard(w, icon: Icons.warning_amber, isWarning: true),
          WaitResult(key: const Key('scanResult'), tiles: _tiles, rules: _rules),
          const SizedBox(height: 16),
          HandSection(
            tiles: _tiles,
            uncertain: _uncertain,
            flowers: _flowers,
            onTapTile: _editTile,
            onAdd: () => _editTile(null),
          ),
          const SizedBox(height: 8),
          Text('簡寫：${tilesToNotation(_tiles)}',
              style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 16),
        ],
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
        _buildControls(),
      ],
    );
  }

  /// 辨識、拍照、選照片的按鈕；深色的是「下一步最可能按的」那顆
  Widget _buildControls() {
    final canUseCamera = _picker.supportsImageSource(ImageSource.camera);
    final waitingToDetect = _imageBytes != null && _result == null;
    final pickPhoto = _busy ? null : () => _pick(ImageSource.gallery);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_imageBytes != null) ...[
          ButtonRow([
            _button(waitingToDetect ? '開始辨識' : '重新辨識', _busy ? null : _detect,
                filled: waitingToDetect),
            if (!_crop.isFull)
              _button('框選整張',
                  _busy ? null : () => setState(() => _crop = NormalizedRect.full)),
          ]),
          const SizedBox(height: 10),
        ],
        ButtonRow([
          if (canUseCamera)
            _button('拍照', _busy ? null : () => _pick(ImageSource.camera),
                filled: !waitingToDetect),
          _button(canUseCamera ? '選相簿' : '選照片', pickPhoto,
              filled: !canUseCamera && !waitingToDetect),
        ]),
      ],
    );
  }

  Widget _button(String text, VoidCallback? onPressed, {bool filled = false}) => filled
      ? FilledButton(onPressed: onPressed, child: Text(text))
      : OutlinedButton(onPressed: onPressed, child: Text(text));

  /// 照片 + 掃描框 + 辨識框
  Widget _buildImage() {
    final size = _imageSize!;
    final result = _result;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 400),
      child: Center(
        heightFactor: 1, // 高度貼齊照片，上下不留空白
        child: AspectRatio(
          aspectRatio: size.width / size.height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(_imageBytes!, fit: BoxFit.fill),
              if (result != null)
                CustomPaint(
                  painter: DetectionPainter(
                    result.detections,
                    result.removed,
                    result.uncertain,
                    result.imageWidth.toDouble(),
                  ),
                ),
              CropFrame(
                rect: _crop,
                enabled: !_busy,
                onChanged: (r) => setState(() => _crop = r),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
