import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../domain/entities/goal.dart';

class QuickProgressInput {
  const QuickProgressInput({
    required this.delta,
    this.note,
  });

  final double delta;
  final String? note;
}

Future<QuickProgressInput?> showQuickProgressSheet({
  required BuildContext context,
  required Goal goal,
}) {
  return showModalBottomSheet<QuickProgressInput>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _QuickProgressSheet(goal: goal),
  );
}

class _QuickProgressSheet extends StatefulWidget {
  const _QuickProgressSheet({required this.goal});

  final Goal goal;

  @override
  State<_QuickProgressSheet> createState() => _QuickProgressSheetState();
}

class _QuickProgressSheetState extends State<_QuickProgressSheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  bool _isNegative = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final defaultStep = widget.goal.stepPresets.isNotEmpty
        ? widget.goal.stepPresets.first
        : 1.0;
    _amountController.text = AppFormatters.formatMetric(defaultStep)
        .replaceAll(',', '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final normalized = _amountController.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed <= 0) {
      setState(() => _errorText = 'Ingresa una cantidad mayor a 0.');
      return;
    }
    final delta = _isNegative ? -parsed : parsed;
    Navigator.of(context).pop(
      QuickProgressInput(delta: delta, note: _noteController.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Registrar avance',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.goal.title} · ${AppFormatters.formatMetricWithUnit(widget.goal.currentValue, widget.goal.unit)} / ${AppFormatters.formatMetricWithUnit(widget.goal.targetValue, widget.goal.unit)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(
                value: false,
                icon: Icon(Icons.add_rounded),
                label: Text('Sumar'),
              ),
              ButtonSegment<bool>(
                value: true,
                icon: Icon(Icons.remove_rounded),
                label: Text('Ajustar (-)'),
              ),
            ],
            selected: {_isNegative},
            onSelectionChanged: (values) {
              setState(() => _isNegative = values.first);
            },
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in widget.goal.stepPresets)
                ActionChip(
                  label: Text(
                    '${_isNegative ? '-' : '+'}${AppFormatters.formatMetric(preset)}',
                  ),
                  onPressed: () {
                    setState(() {
                      _errorText = null;
                      _amountController.text = AppFormatters.formatMetric(preset)
                          .replaceAll(',', '');
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: widget.goal.unit.isEmpty
                  ? 'Cantidad'
                  : 'Cantidad (${widget.goal.unit})',
              errorText: _errorText,
              prefixText: _isNegative ? '- ' : '+ ',
            ),
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nota (opcional)',
              hintText: 'Ej. Entrenamiento matutino, depósito quincenal...',
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _submit,
              child: Text(
                _isNegative ? 'Guardar ajuste' : 'Sumar al progreso',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
