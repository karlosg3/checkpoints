import 'package:material_ui/material_ui.dart';

class CheckpointsBrandMark extends StatelessWidget {
  const CheckpointsBrandMark({
    super.key,
    this.size = 34,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/icon/app_icon.png',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => ColoredBox(
          color: const Color(0xFF18171D),
          child: Center(
            child: Icon(
              Icons.flag_rounded,
              color: const Color(0xFF22C55E),
              size: size * 0.6,
            ),
          ),
        ),
      ),
    );
  }
}
