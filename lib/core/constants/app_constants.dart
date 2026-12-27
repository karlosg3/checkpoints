import 'package:material_ui/material_ui.dart';

import '../../features/goals/domain/entities/goal_category.dart';

class AppConstants {
  AppConstants._();

  static const String appName = 'Checkpoints';
  static const int targetYear = 2027;
  static const String githubOwner = 'karlosg3';
  static const String githubRepo = 'checkpoints';
  static const String fallbackAppVersion = '1.0.0';
  static const String githubReleasesUrl =
      'https://github.com/$githubOwner/$githubRepo/releases';

  static const List<String> monthNames = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static const List<String> shortMonthNames = [
    'Ene',
    'Feb',
    'Mar',
    'Abr',
    'May',
    'Jun',
    'Jul',
    'Ago',
    'Sep',
    'Oct',
    'Nov',
    'Dic',
  ];

  static const List<GoalCategory> defaultCategories = [
    GoalCategory(
      id: 'personal',
      name: 'Personal',
      iconKey: 'person',
      colorValue: 0xFF3B82F6,
      isDefault: true,
    ),
    GoalCategory(
      id: 'physical',
      name: 'Logros Físicos',
      iconKey: 'fitness',
      colorValue: 0xFF22C55E,
      isDefault: true,
    ),
    GoalCategory(
      id: 'economic',
      name: 'Económicos',
      iconKey: 'wallet',
      colorValue: 0xFFF59E0B,
      isDefault: true,
    ),
    GoalCategory(
      id: 'car',
      name: 'Del Carro',
      iconKey: 'car',
      colorValue: 0xFFEF4444,
      isDefault: true,
    ),
    GoalCategory(
      id: 'relationship',
      name: 'Relaciones',
      iconKey: 'people',
      colorValue: 0xFFEC4899,
      isDefault: true,
    ),
    GoalCategory(
      id: 'psychological',
      name: 'Plenitud Psicológica',
      iconKey: 'mind',
      colorValue: 0xFF8B5CF6,
      isDefault: true,
    ),
  ];

  static const Map<String, IconData> categoryIcons = {
    'person': Icons.person_outline_rounded,
    'fitness': Icons.fitness_center_rounded,
    'wallet': Icons.account_balance_wallet_outlined,
    'car': Icons.directions_car_outlined,
    'people': Icons.people_outline_rounded,
    'heart': Icons.favorite_border_rounded,
    'mind': Icons.self_improvement_rounded,
    'star': Icons.auto_awesome_outlined,
    'book': Icons.menu_book_rounded,
    'work': Icons.work_outline_rounded,
    'travel': Icons.flight_takeoff_rounded,
    'home': Icons.home_outlined,
    'flag': Icons.flag_outlined,
  };

  static const List<int> categoryColorOptions = [
    0xFF3B82F6,
    0xFF22C55E,
    0xFFF59E0B,
    0xFFEF4444,
    0xFFEC4899,
    0xFF8B5CF6,
    0xFF06B6D4,
    0xFF14B8A6,
    0xFFF97316,
    0xFF6366F1,
  ];

  static IconData iconForKey(String key) {
    return categoryIcons[key] ?? Icons.flag_outlined;
  }

  static String monthName(int month) {
    if (month < 1 || month > 12) return '';
    return monthNames[month - 1];
  }

  static String shortMonthName(int month) {
    if (month < 1 || month > 12) return '';
    return shortMonthNames[month - 1];
  }
}
