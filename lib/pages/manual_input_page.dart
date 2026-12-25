import 'package:flutter/material.dart';

import '../core/mahjong/mahjong.dart';
import '../theme.dart';
import 'common_widgets.dart';

/// 手動輸入手牌簡寫，顯示聽哪些牌（階段一的畫面）。
class WaitCalculatorPage extends StatefulWidget {
  const WaitCalculatorPage({super.key});

  @override
  State<WaitCalculatorPage> createState() => _WaitCalculatorPageState();
}

class _WaitCalculatorPageState extends State<WaitCalculatorPage> {
  final _controller = TextEditingController(text: '1112345678999m123p');
  MahjongRules _rules = MahjongRules.presets.first; // 預設：台灣牌
  List<Tile> _tiles = [];
  String? _error; // 簡寫格式錯誤

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _calculate() {
    setState(() {
      try {
        _tiles = parseTiles(_controller.text);
        _error = null;
      } on FormatException catch (e) {
        _error = '格式錯誤：${e.message}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: '手動輸入',
      top: [
        RulesSwitch(
          value: _rules,
          onChanged: (r) {
            _rules = r;
            _calculate();
          },
        ),
        const SizedBox(height: 10),
        Text(
          '${_rules.name}：手牌 ${_rules.handSize} 張（有吃碰時只輸入手上剩下的牌）',
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      ],
      children: [
        const SizedBox(height: 4),
        TextField(
          key: const Key('handInput'),
          controller: _controller,
          decoration: const InputDecoration(
            labelText: '手牌',
            hintText: '例：123m456p789s1122z',
            helperText: 'm=萬　p=筒　s=條　z=東南西北中發白（1z～7z）',
            helperMaxLines: 2,
          ),
          onSubmitted: (_) => _calculate(),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: _calculate, child: const Text('計算聽牌')),
        const SizedBox(height: 20),
        if (_error != null)
          NoticeCard(_error!, icon: Icons.error_outline, isWarning: true)
        else ...[
          WaitResult(key: const Key('manualResult'), tiles: _tiles, rules: _rules),
          if (_tiles.isNotEmpty) ...[
            const SizedBox(height: 16),
            HandSection(title: '你輸入的手牌', tiles: _tiles),
          ],
        ],
      ],
    );
  }
}
