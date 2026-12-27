class GoalCategory {
  const GoalCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String iconKey;
  final int colorValue;
  final bool isDefault;

  GoalCategory copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? colorValue,
    bool? isDefault,
  }) {
    return GoalCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalCategory &&
        other.id == id &&
        other.name == name &&
        other.iconKey == iconKey &&
        other.colorValue == colorValue &&
        other.isDefault == isDefault;
  }

  @override
  int get hashCode => Object.hash(id, name, iconKey, colorValue, isDefault);
}
