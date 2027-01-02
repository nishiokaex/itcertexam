import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:itcertexam/data/content_repository.dart';
import 'package:itcertexam/providers/content_provider.dart';
import 'package:itcertexam/providers/progress_provider.dart';

import '../home/fixtures.dart' show fixedNow;

const examA = 'exam-a';
const examB = 'exam-b';

const titleA = 'AWS認定クラウドプラクティショナー';
const titleB = 'AWS認定ソリューションアーキテクト – アソシエイト';
const titleBEn = 'AWS Certified Solutions Architect – Associate';

Map<String, String> _text(String ja, String en) => {'ja': ja, 'en': en};

/// 2章（各2節）の試験。節IDと問題IDはどちらの試験でも同じにして、混ざれば分かるようにする。
/// 章名と節名は [name] で見分ける。
Map<String, Object> _exam(String id, String name, String code, Object title) =>
    {
      'schemaVersion': 1,
      'id': id,
      'code': code,
      'vendor': 'Test',
      'title': title,
      'languages': ['ja', 'en'],
      'questionFiles': ['questions.json'],
      'chapters': [
        for (final c in [0, 1])
          {
            'id': 'c$c',
            'title': _text('$name章$c', '$name chapter $c'),
            'weight': 50,
            'sections': [
              for (final s in [0, 1])
                {
                  'id': 'c$c-s$s',
                  'title': _text('$name節$c-$s', '$name section $c-$s'),
                },
            ],
          },
      ],
    };

Map<String, Object> _questions(String name) => {
  'schemaVersion': 1,
  'questions': [
    for (final section in ['c0-s0', 'c0-s1', 'c1-s0', 'c1-s1'])
      {
        'id': '$section#1',
        'sectionId': section,
        'type': 'single',
        'question': _text('$name問題$section', '$name question $section'),
        'choices': [
          for (final (id, ja, en) in [
            ('a', '正しい', 'Right'),
            ('b', '誤り', 'Wrong'),
          ])
            {'id': id, 'text': _text(ja, en), 'explanation': _text(ja, en)},
        ],
        'answerIds': ['a'],
        'explanation': _text('解説', 'Explanation'),
        'references': ['https://example.com/'],
      },
  ],
};

/// 試験データを持つ AssetBundle。[failing] に入れたファイルは読み込みに失敗する。
class ExamBundle extends CachingAssetBundle {
  ExamBundle({this.examIds = const [examA, examB]});

  final List<String> examIds;
  final failing = <String>{};

  /// 読んだファイル。キャッシュから返したものは含まない。
  final loaded = <String>[];

  late final _files = <String, Object>{
    'exams.json': {
      'schemaVersion': 1,
      'exams': [
        for (final id in examIds) {'id': id},
      ],
    },
    '$examA/exam.json': _exam(
      examA,
      'A',
      'AAA-01',
      _text(titleA, 'AWS Certified Cloud Practitioner'),
    ),
    '$examA/questions.json': _questions('A'),
    '$examB/exam.json': _exam(examB, 'B', 'BBB-02', _text(titleB, titleBEn)),
    '$examB/questions.json': _questions('B'),
  };

  @override
  Future<ByteData> load(String key) async {
    final name = key.replaceFirst('assets/content/', '');
    loaded.add(name);
    final file = _files[name];
    if (file == null || failing.contains(name)) {
      throw StateError('Cannot load $name');
    }
    return ByteData.sublistView(utf8.encode(jsonEncode(file)));
  }
}

List<Override> examOverrides(ExamBundle bundle, {DateTime Function()? clock}) =>
    [
      contentRepositoryProvider.overrideWithValue(
        ContentRepository(bundle: bundle),
      ),
      clockProvider.overrideWithValue(clock ?? () => fixedNow),
    ];
