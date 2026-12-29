/// Identifies each of the three Checkpoints Android home-screen widgets.
enum HomeWidgetKind {
  year('year'),
  month('month'),
  pinned('pinned');

  const HomeWidgetKind(this.wireValue);

  final String wireValue;
}

/// Serialized presentation payload for a single Android AppWidget slot.
class HomeWidgetSlotPayload {
  const HomeWidgetSlotPayload({
    required this.eyebrow,
    required this.title,
    required this.categoryLabel,
    required this.metricLabel,
    required this.percent,
    required this.hasGoal,
    required this.isCompleted,
    required this.isProgressBased,
    this.goalId,
    this.footerNote,
  });

  final String eyebrow;
  final String title;
  final String categoryLabel;
  final String metricLabel;
  final int percent;
  final bool hasGoal;
  final bool isCompleted;
  final bool isProgressBased;
  final String? goalId;
  final String? footerNote;

  Map<String, dynamic> toMap() => {
        'eyebrow': eyebrow,
        'title': title,
        'categoryLabel': categoryLabel,
        'metricLabel': metricLabel,
        'percent': percent.clamp(0, 100),
        'hasGoal': hasGoal,
        'isCompleted': isCompleted,
        'isProgressBased': isProgressBased,
        'goalId': goalId ?? '',
        'footerNote': footerNote ?? '',
      };
}

/// Combined snapshot pushed atomically to Android AppWidgetProviders.
class HomeWidgetsSnapshot {
  const HomeWidgetsSnapshot({
    required this.year,
    required this.month,
    required this.pinned,
  });

  final HomeWidgetSlotPayload year;
  final HomeWidgetSlotPayload month;
  final HomeWidgetSlotPayload pinned;

  Map<String, dynamic> toMap() => {
        'year': year.toMap(),
        'month': month.toMap(),
        'pinned': pinned.toMap(),
      };
}
