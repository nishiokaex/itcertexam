import 'json_fields.dart';
import 'localized_text.dart';

/// exams.json: 収録している試験の一覧。
class ExamIndex {
  const ExamIndex(this.examIds);

  factory ExamIndex.fromJson(JsonMap json) {
    checkSchemaVersion(json);
    return ExamIndex([
      for (final exam in readList<JsonMap>(json, 'exams'))
        readField<String>(exam, 'id'),
    ]);
  }

  final List<String> examIds;
}

/// exam.json: 試験の章、節、配点。
class Exam {
  const Exam({
    required this.id,
    required this.code,
    required this.vendor,
    required this.title,
    required this.languages,
    required this.questionFiles,
    required this.chapters,
  });

  factory Exam.fromJson(JsonMap json) {
    checkSchemaVersion(json);
    return Exam(
      id: readField<String>(json, 'id'),
      code: readField<String>(json, 'code'),
      vendor: readField<String>(json, 'vendor'),
      title: LocalizedText.fromJson(json, 'title'),
      languages: readList<String>(json, 'languages'),
      questionFiles: readList<String>(json, 'questionFiles'),
      chapters: [
        for (final chapter in readList<JsonMap>(json, 'chapters'))
          Chapter.fromJson(chapter),
      ],
    );
  }

  final String id;
  final String code;
  final String vendor;
  final LocalizedText title;

  /// 先頭が、表示言語の本文が無いときに使う言語。
  final List<String> languages;
  final List<String> questionFiles;
  final List<Chapter> chapters;
}

class Chapter {
  const Chapter({
    required this.id,
    required this.title,
    required this.weight,
    required this.sections,
  });

  factory Chapter.fromJson(JsonMap json) => Chapter(
    id: readField<String>(json, 'id'),
    title: LocalizedText.fromJson(json, 'title'),
    weight: readField<int>(json, 'weight'),
    sections: [
      for (final section in readList<JsonMap>(json, 'sections'))
        Section.fromJson(section),
    ],
  );

  final String id;
  final LocalizedText title;

  /// 出題比率（%）。
  final int weight;
  final List<Section> sections;
}

class Section {
  const Section({required this.id, required this.title});

  factory Section.fromJson(JsonMap json) => Section(
    id: readField<String>(json, 'id'),
    title: LocalizedText.fromJson(json, 'title'),
  );

  final String id;
  final LocalizedText title;
}
