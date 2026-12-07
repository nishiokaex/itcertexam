import 'dart:convert';

// 実データと同じ型（jsonDecode の結果）にして、テストが入れ子を書き換えられるようにする。
Map<String, dynamic> _decoded(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

Map<String, dynamic> examJson() => _decoded({
  'schemaVersion': 1,
  'id': 'sample-exam',
  'code': 'SMP-01',
  'vendor': 'Sample',
  'title': {'ja': 'サンプル試験', 'en': 'Sample Exam'},
  'languages': ['ja', 'en'],
  'questionFiles': ['questions.json'],
  'chapters': [
    {
      'id': 'basics',
      'title': {'ja': '基礎', 'en': 'Basics'},
      'weight': 100,
      'sections': [
        {
          'id': 'intro',
          'title': {'ja': '入門', 'en': 'Intro'},
        },
      ],
    },
  ],
});

Map<String, dynamic> questionJson() => _decoded({
  'id': 'q0001',
  'sectionId': 'intro',
  'type': 'single',
  'question': {'ja': '問題', 'en': 'Question'},
  'choices': [
    for (final id in ['a', 'b', 'c'])
      {
        'id': id,
        'text': {'ja': '選択肢$id', 'en': 'Choice $id'},
        'explanation': {'ja': '解説$id', 'en': 'Why $id'},
      },
  ],
  'answerIds': ['b'],
  'explanation': {'ja': '全体の解説', 'en': 'Overall'},
  'references': ['https://example.com/doc'],
});
