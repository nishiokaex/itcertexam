import 'package:flutter/widgets.dart';

/// 文字が1.5倍以上のとき true。横並びの行は、ラベルやボタンを下に回して折り返す。
/// 小さなラベルを `FittedBox` で縮めると、拡大した意味がなくなる。
bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) >= 24;
