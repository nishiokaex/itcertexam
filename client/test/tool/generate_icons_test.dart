import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/generate_icons.dart';

/// 画素 (u, v)（0〜1）の RGBA。
List<int> _pixel(Uint8List rgba, int size, double u, double v) {
  final i = ((v * size).floor() * size + (u * size).floor()) * 4;
  return rgba.sublist(i, i + 4);
}

void main() {
  final client = Directory.current;

  group('図柄', () {
    const size = 400;
    final shape = IconShape(IconStyle.standard);
    final rgba = render(IconStyle.standard, size);
    const blue = [0x25, 0x63, 0xEB, 255];
    const white = [255, 255, 255, 255];

    test('背景は青 #2563EB、タイルは白', () {
      expect(_pixel(rgba, size, 0.02, 0.02), blue);
      // 4枚のタイルの中心。右上は、チェックを避けた左上寄りの点。
      expect(_pixel(rgba, size, 0.30, 0.30), white);
      expect(_pixel(rgba, size, 0.30, 0.70), white);
      expect(_pixel(rgba, size, 0.70, 0.70), white);
      expect(_pixel(rgba, size, 0.62, 0.24), white);
    });

    test('チェックは右上の1枚だけにあり、青で抜けている', () {
      // タイルの一辺は (0.61 - 0.061) / 2、原点は 0.195、間隔は 0.061。
      // 右上のタイルの中で、チェックの長い線の中点にあたる点。
      const tile = 0.2745;
      const pitch = tile + 0.061;
      const u = 0.195 + tile * 0.595;
      const v = 0.195 + tile * 0.51;
      expect(_pixel(rgba, size, u + pitch, v), blue);
      expect(shape.tileAt(u + pitch, v), isFalse);
      // 同じ位置は、他の3枚では白のまま。
      expect(_pixel(rgba, size, u, v), white);
      expect(_pixel(rgba, size, u, v + pitch), white);
      expect(_pixel(rgba, size, u + pitch, v + pitch), white);
    });

    test('前景は透明の上にタイルだけを置き、チェックは透明で抜ける', () {
      final fg = render(IconStyle.foreground, size);
      expect(_pixel(fg, size, 0.02, 0.02)[3], 0);
      expect(_pixel(fg, size, 0.38, 0.38), white);
      // 全体の46%に収まる（端の画素は透明）。
      expect(_pixel(fg, size, 0.26, 0.5)[3], 0);
      expect(_pixel(fg, size, 0.74, 0.5)[3], 0);
    });

    test('同じ入力から同じバイト列が出る', () {
      final a = IconFile('x', 96, IconStyle.legacy).bytes();
      final b = IconFile('x', 96, IconStyle.legacy).bytes();
      expect(a, b);
    });
  });

  group('書き出したファイル', () {
    final plan = iconPlan(client);

    test('一覧に、必要なサイズが揃っている', () {
      final sizes = {for (final f in plan) f.path: f.size};
      const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      expect(sizes['$ios/Icon-App-1024x1024@1x.png'], 1024);
      expect(sizes['$ios/Icon-App-60x60@3x.png'], 180);
      expect(sizes['$ios/Icon-App-83.5x83.5@2x.png'], 167);
      const res = 'android/app/src/main/res';
      expect(sizes['$res/mipmap-mdpi/ic_launcher.png'], 48);
      expect(sizes['$res/mipmap-xxxhdpi/ic_launcher.png'], 192);
      expect(sizes['$res/mipmap-mdpi/ic_launcher_foreground.png'], 108);
      expect(sizes['$res/mipmap-xxxhdpi/ic_launcher_foreground.png'], 432);
      expect(sizes['web/icons/Icon-192.png'], 192);
      expect(sizes['web/icons/Icon-maskable-512.png'], 512);
      expect(sizes['web/favicon.png'], 32);
    });

    test('リポジトリのファイルは、生成器の出力と一致する（再実行で同じ）', () {
      for (final file in plan) {
        final actual = File('${client.path}/${file.path}').readAsBytesSync();
        expect(actual, file.bytes(), reason: file.path);
      }
    });

    test('iOS のアイコンは透過を持たない（RGB）', () {
      for (final file in plan.where((f) => f.path.startsWith('ios/'))) {
        final header = File('${client.path}/${file.path}').readAsBytesSync();
        // IHDR: 幅、高さ、ビット深度 8、色タイプ 2（RGB。6 は RGBA）。
        final data = ByteData.sublistView(header);
        expect(data.getUint32(16), file.size, reason: file.path);
        expect(data.getUint32(20), file.size, reason: file.path);
        expect(header[24], 8, reason: file.path);
        expect(header[25], 2, reason: file.path);
      }
    });

    test('Android のアダプティブアイコンが、前景と背景の色を参照する', () {
      const res = 'android/app/src/main/res';
      final icon = File('${client.path}/$res/mipmap-anydpi-v26/ic_launcher.xml')
          .readAsStringSync();
      expect(icon, contains('@color/ic_launcher_background'));
      expect(icon, contains('@mipmap/ic_launcher_foreground'));
      final color = File(
        '${client.path}/$res/values/ic_launcher_background.xml',
      ).readAsStringSync();
      expect(color, contains('#2563EB'));
    });
  });
}
