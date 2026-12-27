import '../../domain/entities/goal_category.dart';

class GoalCategoryModel {
  const GoalCategoryModel({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.isDefault,
  });

  final String id;
  final String name;
  final String iconKey;
  final int colorValue;
  final bool isDefault;

  factory GoalCategoryModel.fromEntity(GoalCategory entity) {
    return GoalCategoryModel(
      id: entity.id,
      name: entity.name,
      iconKey: entity.iconKey,
      colorValue: entity.colorValue,
      isDefault: entity.isDefault,
    );
  }

  GoalCategory toEntity() {
    return GoalCategory(
      id: id,
      name: name,
      iconKey: iconKey,
      colorValue: colorValue,
      isDefault: isDefault,
    );
  }

  factory GoalCategoryModel.fromJson(Map<String, dynamic> json) {
    return GoalCategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      iconKey: json['iconKey'] as String? ?? 'flag',
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF3B82F6,
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'iconKey': iconKey,
      'colorValue': colorValue,
      'isDefault': isDefault,
    };
  }
}
