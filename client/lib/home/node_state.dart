/// 節の見た目を決める状態。ロックと習熟度の矛盾した組み合わせは作れない。
sealed class NodeState {
  const NodeState();
}

final class Locked extends NodeState {
  const Locked();
}

/// 習熟度0の、おすすめの1節。
final class Recommended extends NodeState {
  const Recommended();
}

final class Learnable extends NodeState {
  const Learnable({required this.mastery, this.reviewDue = false})
    : assert(0 <= mastery && mastery <= 2);

  final int mastery;
  final bool reviewDue;

  @override
  bool operator ==(Object other) =>
      other is Learnable &&
      other.mastery == mastery &&
      other.reviewDue == reviewDue;

  @override
  int get hashCode => Object.hash(mastery, reviewDue);
}

/// 習熟度3。
final class Mastered extends NodeState {
  const Mastered({this.reviewDue = false});

  final bool reviewDue;

  @override
  bool operator ==(Object other) =>
      other is Mastered && other.reviewDue == reviewDue;

  @override
  int get hashCode => reviewDue.hashCode;
}
