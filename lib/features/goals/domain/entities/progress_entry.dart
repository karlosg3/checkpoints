class ProgressEntry {
  const ProgressEntry({
    required this.id,
    required this.goalId,
    required this.delta,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String goalId;
  final double delta;
  final String? note;
  final DateTime createdAt;

  ProgressEntry copyWith({
    String? id,
    String? goalId,
    double? delta,
    String? note,
    DateTime? createdAt,
  }) {
    return ProgressEntry(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      delta: delta ?? this.delta,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProgressEntry &&
        other.id == id &&
        other.goalId == goalId &&
        other.delta == delta &&
        other.note == note &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(id, goalId, delta, note, createdAt);
}
