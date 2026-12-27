import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/goal.dart';
import '../../domain/entities/goal_category.dart';
import '../../domain/entities/goal_enums.dart';
import '../../domain/usecases/create_consequent_goal_usecase.dart';
import '../../domain/usecases/create_goal_usecase.dart';
import '../providers/goals_state_provider.dart';

Future<Goal?> showCreateGoalSheet({
  required BuildContext context,
  GoalScope initialScope = GoalScope.month,
  int? initialMonth,
  Goal? editingGoal,
  Goal? parentGoalForConsequent,
}) {
  return showModalBottomSheet<Goal>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _CreateGoalSheet(
      initialScope: initialScope,
      initialMonth: initialMonth,
      editingGoal: editingGoal,
      parentGoalForConsequent: parentGoalForConsequent,
    ),
  );
}

class _CreateGoalSheet extends ConsumerStatefulWidget {
  const _CreateGoalSheet({
    required this.initialScope,
    this.initialMonth,
    this.editingGoal,
    this.parentGoalForConsequent,
  });

  final GoalScope initialScope;
  final int? initialMonth;
  final Goal? editingGoal;
  final Goal? parentGoalForConsequent;

  @override
  ConsumerState<_CreateGoalSheet> createState() => _CreateGoalSheetState();
}

class _CreateGoalSheetState extends ConsumerState<_CreateGoalSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _targetController = TextEditingController(text: '10');
  final _unitController = TextEditingController();
  final _presetsController = TextEditingController(text: '1, 5, 10');

  late GoalScope _scope;
  late int _selectedMonth;
  late String _categoryId;
  late GoalTrackingType _trackingType;
  bool _saving = false;

  bool get _isEditing => widget.editingGoal != null;
  bool get _isConsequent => widget.parentGoalForConsequent != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.editingGoal;
    final parent = widget.parentGoalForConsequent;

    if (edit != null) {
      _titleController.text = edit.title;
      _descController.text = edit.description ?? '';
      _scope = edit.scope;
      _selectedMonth = edit.month ?? 1;
      _categoryId = edit.categoryId;
      _trackingType = edit.trackingType;
      _targetController.text =
          AppFormatters.formatMetric(edit.targetValue).replaceAll(',', '');
      _unitController.text = edit.unit;
      _presetsController.text = edit.stepPresets
          .map((e) => AppFormatters.formatMetric(e).replaceAll(',', ''))
          .join(', ');
    } else if (parent != null) {
      _scope = parent.scope;
      if (parent.scope == GoalScope.month) {
        final nextMonth = (parent.month ?? 1) < 12 ? (parent.month ?? 1) + 1 : 12;
        _selectedMonth = nextMonth;
      } else {
        _selectedMonth = widget.initialMonth ?? 1;
      }
      _categoryId = parent.categoryId;
      _trackingType = parent.trackingType;
      if (parent.isProgressBased) {
        _targetController.text = AppFormatters.formatMetric(
          parent.targetValue * 1.5,
        ).replaceAll(',', '');
        _unitController.text = parent.unit;
        _presetsController.text = parent.stepPresets
            .map((e) => AppFormatters.formatMetric(e).replaceAll(',', ''))
            .join(', ');
      }
    } else {
      _scope = widget.initialScope;
      _selectedMonth = widget.initialMonth ?? 1;
      _categoryId = AppConstants.defaultCategories.first.id;
      _trackingType = GoalTrackingType.direct;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    _presetsController.dispose();
    super.dispose();
  }

  List<double> _parsePresets(String raw) {
    final items = raw
        .split(',')
        .map((e) => double.tryParse(e.trim().replaceAll(',', '.')))
        .whereType<double>()
        .where((v) => v > 0)
        .toList();
    return items.isEmpty ? const [1, 5, 10] : items;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    try {
      final notifier = ref.read(checkpointsProvider.notifier);
      final targetValue = double.tryParse(
            _targetController.text.trim().replaceAll(',', '.'),
          ) ??
          1;
      final presets = _parsePresets(_presetsController.text);

      Goal saved;
      if (_isEditing) {
        final original = widget.editingGoal!;
        saved = await notifier.updateGoal(
          original.copyWith(
            title: _titleController.text.trim(),
            description: _descController.text.trim().isEmpty
                ? null
                : _descController.text.trim(),
            clearDescription: _descController.text.trim().isEmpty,
            scope: _scope,
            month: _scope == GoalScope.month ? _selectedMonth : null,
            clearMonth: _scope != GoalScope.month,
            categoryId: _categoryId,
            trackingType: _trackingType,
            targetValue:
                _trackingType == GoalTrackingType.progress ? targetValue : 1,
            unit: _unitController.text.trim(),
            stepPresets: presets,
          ),
        );
      } else if (_isConsequent) {
        saved = await notifier.createConsequentGoal(
          CreateConsequentGoalParams(
            parentGoalId: widget.parentGoalForConsequent!.id,
            title: _titleController.text.trim(),
            description: _descController.text.trim(),
            scope: _scope,
            month: _scope == GoalScope.month ? _selectedMonth : null,
            categoryId: _categoryId,
            trackingType: _trackingType,
            targetValue: targetValue,
            unit: _unitController.text.trim(),
            stepPresets: presets,
          ),
        );
      } else {
        saved = await notifier.createGoal(
          CreateGoalParams(
            title: _titleController.text.trim(),
            description: _descController.text.trim(),
            year: AppConstants.targetYear,
            scope: _scope,
            month: _scope == GoalScope.month ? _selectedMonth : null,
            categoryId: _categoryId,
            trackingType: _trackingType,
            targetValue: targetValue,
            unit: _unitController.text.trim(),
            stepPresets: presets,
          ),
        );
      }

      if (mounted) {
        Navigator.of(context).pop(saved);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final state = ref.watch(checkpointsProvider).value;
    final categories = state?.categories ?? AppConstants.defaultCategories;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final headerTitle = _isEditing
        ? 'Editar Checkpoint'
        : (_isConsequent ? 'Nuevo Checkpoint consecuente' : 'Nuevo Checkpoint 2027');

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              headerTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            if (_isConsequent) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.route_rounded, color: colors.primary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Continúa después de: ${widget.parentGoalForConsequent!.title}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: '¿Qué quieres lograr?',
                hintText: 'Ej. Correr 10 km, Ahorrar 50,000 MXN...',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Escribe un título para tu checkpoint.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descController,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Detalles o motivación (opcional)',
                hintText: '¿Por qué es importante para ti en 2027?',
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Horizonte 2027',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<GoalScope>(
                segments: const [
                  ButtonSegment(
                    value: GoalScope.year,
                    label: Text('Del año'),
                  ),
                  ButtonSegment(
                    value: GoalScope.month,
                    label: Text('Por mes'),
                  ),
                  ButtonSegment(
                    value: GoalScope.undated,
                    label: Text('Sin fecha'),
                  ),
                ],
                selected: {_scope},
                onSelectionChanged: (set) {
                  setState(() => _scope = set.first);
                },
              ),
            ),
            if (_scope == GoalScope.month) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _selectedMonth,
                decoration: const InputDecoration(labelText: 'Mes de 2027'),
                items: [
                  for (var m = 1; m <= 12; m++)
                    DropdownMenuItem(
                      value: m,
                      child: Text('${AppConstants.monthName(m)} 2027'),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _selectedMonth = value);
                },
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'Categoría de logro',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final GoalCategory cat in categories)
                  ChoiceChip(
                    selected: _categoryId == cat.id,
                    avatar: Icon(
                      AppConstants.iconForKey(cat.iconKey),
                      size: 16,
                      color: Color(cat.colorValue),
                    ),
                    label: Text(cat.name),
                    onSelected: (_) => setState(() => _categoryId = cat.id),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Tipo de seguimiento',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<GoalTrackingType>(
                segments: const [
                  ButtonSegment(
                    value: GoalTrackingType.direct,
                    icon: Icon(Icons.check_circle_outline_rounded),
                    label: Text('Directa'),
                  ),
                  ButtonSegment(
                    value: GoalTrackingType.progress,
                    icon: Icon(Icons.trending_up_rounded),
                    label: Text('Por progreso'),
                  ),
                ],
                selected: {_trackingType},
                onSelectionChanged: (set) {
                  setState(() => _trackingType = set.first);
                },
              ),
            ),
            if (_trackingType == GoalTrackingType.progress) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _targetController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Meta objetivo',
                        hintText: '100',
                      ),
                      validator: (v) {
                        if (_trackingType != GoalTrackingType.progress) {
                          return null;
                        }
                        final parsed = double.tryParse(
                          (v ?? '').trim().replaceAll(',', '.'),
                        );
                        if (parsed == null || parsed <= 0) {
                          return 'Mayor a 0';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _unitController,
                      decoration: const InputDecoration(
                        labelText: 'Unidad',
                        hintText: 'km, MXN, libros',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _presetsController,
                decoration: const InputDecoration(
                  labelText: 'Botones rápidos de suma',
                  hintText: '1, 5, 10',
                  helperText: 'Valores separados por coma para sumar en 1 toque',
                ),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _isEditing
                            ? 'Guardar cambios'
                            : (_isConsequent
                                ? 'Crear Checkpoint consecuente'
                                : 'Crear Checkpoint'),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
