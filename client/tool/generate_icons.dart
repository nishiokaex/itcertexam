// アプリアイコンを描いて、iOS、Android、Web の各サイズに書き出す。
//
//   cd client && dart run tool/generate_icons.dart
//
// 意匠は docs/design/12-polish-accessibility-icon.md。青い背景に、白い角丸の
// 正方形を 2×2 に並べ、右上の1枚だけ、チェックを抜く（4択の1つが正解）。
// 外部のライブラリも画像ツールも使わない。図形を距離で判定して4×4で塗り、
// PNG を自前で書くので、何度実行しても同じファイルになる。
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// 背景。アプリの操作色 `AppColors.primary`。
const _blue = (0x25, 0x63, 0xEB);
const _white = (0xFF, 0xFF, 0xFF);

/// 1画素あたりの標本数（縦横）。
const _samples = 4;

/// 背景の塗り方。
enum Backdrop {
  /// 全面を青で塗る（iOS、Web）。
  full,

  /// 青い角丸の正方形。外は透明（Android 7.1 以前の旧形式）。
  roundedSquare,

  /// 透明（Android のアダプティブアイコンの前景。背景は別に青を持つ）。
  none,
}

/// アイコンの描き方。[block] は、4枚のタイルを合わせた正方形の、一辺に対する割合。
class IconStyle {
  const IconStyle({required this.block, required this.backdrop});

  final double block;
  final Backdrop backdrop;

  /// iOS、Web の標準。端末が角を丸める。
  static const standard = IconStyle(block: 0.61, backdrop: Backdrop.full);

  /// ファビコン。小さいので、図形を大きめに描く。
  static const favicon = IconStyle(block: 0.80, backdrop: Backdrop.full);

  /// Android 7.1 以前。自分で角を丸める。
  static const legacy = IconStyle(
    block: 0.56,
    backdrop: Backdrop.roundedSquare,
  );

  /// Android のアダプティブアイコンの前景。端末の形の切り抜き（最大で直径 72/108）に
  /// タイルの角が掛からないよう、全体の46%に収める。
  static const foreground = IconStyle(block: 0.46, backdrop: Backdrop.none);

  /// Web のマスカブルアイコン。安全域は中心から40%の円。
  static const maskable = IconStyle(block: 0.50, backdrop: Backdrop.full);
}

class _Rect {
  const _Rect(this.x, this.y, this.size, this.radius);

  final double x;
  final double y;
  final double size;
  final double radius;

  /// 角丸の正方形の内側か。
  bool contains(double px, double py) {
    final half = size / 2;
    final dx = (px - (x + half)).abs() - (half - radius);
    final dy = (py - (y + half)).abs() - (half - radius);
    final outside = math.sqrt(
      math.pow(math.max(dx, 0), 2) + math.pow(math.max(dy, 0), 2),
    );
    return outside + math.min(math.max(dx, dy), 0) <= radius;
  }
}

/// 太さのある線分（端は丸い）。
class _Stroke {
  const _Stroke(this.ax, this.ay, this.bx, this.by, this.width);

  final double ax;
  final double ay;
  final double bx;
  final double by;
  final double width;

  bool contains(double px, double py) {
    final abx = bx - ax;
    final aby = by - ay;
    final t = (((px - ax) * abx + (py - ay) * aby) / (abx * abx + aby * aby))
        .clamp(0.0, 1.0);
    final dx = px - (ax + abx * t);
    final dy = py - (ay + aby * t);
    return dx * dx + dy * dy <= width * width / 4;
  }
}

/// 図形。座標は、アイコン全体を 0〜1 にした値。
class IconShape {
  IconShape(this.style) {
    final block = style.block;
    final gap = block * 0.10;
    final tile = (block - gap) / 2;
    final origin = (1 - block) / 2;
    for (final row in [0, 1]) {
      for (final column in [0, 1]) {
        _tiles.add(
          _Rect(
            origin + column * (tile + gap),
            origin + row * (tile + gap),
            tile,
            tile * 0.26,
          ),
        );
      }
    }
    // 右上のタイル（行0、列1）の中に、チェックを描く。
    final topRight = _tiles[1];
    double x(double u) => topRight.x + topRight.size * u;
    double y(double v) => topRight.y + topRight.size * v;
    final width = topRight.size * 0.14;
    _check = [
      _Stroke(x(0.25), y(0.53), x(0.43), y(0.71), width),
      _Stroke(x(0.43), y(0.71), x(0.76), y(0.31), width),
    ];
    _backdrop = _Rect(0, 0, 1, 0.2);
  }

  final IconStyle style;
  final _tiles = <_Rect>[];
  late final List<_Stroke> _check;
  late final _Rect _backdrop;

  /// タイルの白がある点か。チェックの抜けは含めない。
  bool tileAt(double px, double py) {
    for (final (i, tile) in _tiles.indexed) {
      if (!tile.contains(px, py)) continue;
      if (i == 1 && _check.any((s) => s.contains(px, py))) return false;
      return true;
    }
    return false;
  }

  bool backdropAt(double px, double py) => switch (style.backdrop) {
    Backdrop.full => true,
    Backdrop.roundedSquare => _backdrop.contains(px, py),
    Backdrop.none => false,
  };
}

/// 一辺 [size] の画像を、RGBA の並びで描く。
Uint8List render(IconStyle style, int size) {
  final shape = IconShape(style);
  final pixels = Uint8List(size * size * 4);
  const count = _samples * _samples;
  for (var py = 0; py < size; py++) {
    for (var px = 0; px < size; px++) {
      var backdrop = 0;
      var tile = 0;
      for (var sy = 0; sy < _samples; sy++) {
        for (var sx = 0; sx < _samples; sx++) {
          final u = (px + (sx + 0.5) / _samples) / size;
          final v = (py + (sy + 0.5) / _samples) / size;
          if (shape.tileAt(u, v)) tile++;
          if (shape.backdropAt(u, v)) backdrop++;
        }
      }
      final i = (py * size + px) * 4;
      final tileCoverage = tile / count;
      final backdropCoverage = backdrop / count;
      if (style.backdrop == Backdrop.none) {
        pixels
          ..[i] = _white.$1
          ..[i + 1] = _white.$2
          ..[i + 2] = _white.$3
          ..[i + 3] = (tileCoverage * 255).round();
        continue;
      }
      int mix(int blue, int white) =>
          (blue + (white - blue) * tileCoverage).round();
      pixels
        ..[i] = mix(_blue.$1, _white.$1)
        ..[i + 1] = mix(_blue.$2, _white.$2)
        ..[i + 2] = mix(_blue.$3, _white.$3)
        ..[i + 3] = (backdropCoverage * 255).round();
    }
  }
  return pixels;
}

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = c & 1 == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}

List<int> _chunk(String type, List<int> data) {
  final body = [...ascii.encode(type), ...data];
  final header = ByteData(4)..setUint32(0, data.length);
  final crc = ByteData(4)..setUint32(0, _crc32(body));
  return [...header.buffer.asUint8List(), ...body, ...crc.buffer.asUint8List()];
}

/// RGBA の並びを PNG にする。[alpha] が false なら、アルファの無い RGB で書く
/// （iOS のアイコンは透過を持てない）。
Uint8List encodePng(Uint8List rgba, int size, {required bool alpha}) {
  final rows = BytesBuilder();
  for (var y = 0; y < size; y++) {
    rows.addByte(0);
    for (var x = 0; x < size; x++) {
      final i = (y * size + x) * 4;
      rows.add([rgba[i], rgba[i + 1], rgba[i + 2], if (alpha) rgba[i + 3]]);
    }
  }
  final header = ByteData(13)
    ..setUint32(0, size)
    ..setUint32(4, size)
    ..setUint8(8, 8)
    ..setUint8(9, alpha ? 6 : 2);
  return Uint8List.fromList([
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
    ..._chunk('IHDR', header.buffer.asUint8List()),
    ..._chunk('IDAT', ZLibCodec(level: 9).encode(rows.toBytes())),
    ..._chunk('IEND', const []),
  ]);
}

/// 書き出す1ファイル。
class IconFile {
  const IconFile(this.path, this.size, this.style, {this.alpha = true});

  /// `client/` からの相対パス。
  final String path;
  final int size;
  final IconStyle style;
  final bool alpha;

  Uint8List bytes() => encodePng(render(style, size), size, alpha: alpha);
}

/// `client/` からの相対パスで、書き出すファイルの一覧。iOS の大きさは
/// `Contents.json` から読む（Xcode が要るものと食い違わないように）。
List<IconFile> iconPlan(Directory client) {
  const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  final contents = jsonDecode(
    File('${client.path}/$ios/Contents.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final files = <IconFile>[];
  for (final image in contents['images'] as List<dynamic>) {
    final entry = image as Map<String, dynamic>;
    final name = entry['filename'] as String?;
    if (name == null) continue;
    final points = double.parse((entry['size'] as String).split('x').first);
    final scale = int.parse((entry['scale'] as String).replaceAll('x', ''));
    files.add(
      IconFile(
        '$ios/$name',
        (points * scale).round(),
        IconStyle.standard,
        alpha: false,
      ),
    );
  }

  const res = 'android/app/src/main/res';
  // mdpi を 1 として、旧形式は 48dp、前景は 108dp。
  for (final (density, factor) in [
    ('mdpi', 1.0),
    ('hdpi', 1.5),
    ('xhdpi', 2.0),
    ('xxhdpi', 3.0),
    ('xxxhdpi', 4.0),
  ]) {
    files
      ..add(
        IconFile(
          '$res/mipmap-$density/ic_launcher.png',
          (48 * factor).round(),
          IconStyle.legacy,
        ),
      )
      ..add(
        IconFile(
          '$res/mipmap-$density/ic_launcher_foreground.png',
          (108 * factor).round(),
          IconStyle.foreground,
        ),
      );
  }

  return [
    ...files,
    const IconFile('web/icons/Icon-192.png', 192, IconStyle.standard),
    const IconFile('web/icons/Icon-512.png', 512, IconStyle.standard),
    const IconFile('web/icons/Icon-maskable-192.png', 192, IconStyle.maskable),
    const IconFile('web/icons/Icon-maskable-512.png', 512, IconStyle.maskable),
    const IconFile('web/favicon.png', 32, IconStyle.favicon),
  ];
}

void main() {
  final client = File(Platform.script.toFilePath()).parent.parent;
  for (final file in iconPlan(client)) {
    File('${client.path}/${file.path}').writeAsBytesSync(file.bytes());
    stdout.writeln('${file.size}px  ${file.path}');
  }
}
