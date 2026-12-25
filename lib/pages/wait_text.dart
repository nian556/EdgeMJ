import '../core/mahjong/mahjong.dart';

/// 把聽牌結果轉成文字，例如「聽：一萬、白（十三么）」。
/// 兩個頁面（手動輸入、拍照辨識）共用。
String describeWaits(Map<Tile, Set<WinPattern>> waits) => waits.isEmpty
    ? '沒有聽牌'
    : '聽：${waits.entries.map(_describeWait).join('、')}';

/// 例如「白（十三么）」；一般牌型就只顯示牌名
String _describeWait(MapEntry<Tile, Set<WinPattern>> wait) {
  final special = wait.value
      .where((p) => p != WinPattern.standard)
      .map((p) => p.label);
  return special.isEmpty
      ? wait.key.displayName
      : '${wait.key.displayName}（${special.join('/')}）';
}
