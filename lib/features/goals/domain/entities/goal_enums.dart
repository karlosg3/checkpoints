enum GoalScope {
  year,
  month,
  undated;

  String get label {
    switch (this) {
      case GoalScope.year:
        return 'Meta del año';
      case GoalScope.month:
        return 'Mensual';
      case GoalScope.undated:
        return 'Sin fecha';
    }
  }
}

enum GoalTrackingType {
  direct,
  progress;

  String get label {
    switch (this) {
      case GoalTrackingType.direct:
        return 'Directa';
      case GoalTrackingType.progress:
        return 'Por progreso';
    }
  }
}

enum GoalStatus {
  active,
  completed,
  archived;

  String get label {
    switch (this) {
      case GoalStatus.active:
        return 'Activa';
      case GoalStatus.completed:
        return 'Completada';
      case GoalStatus.archived:
        return 'Archivada';
    }
  }
}
