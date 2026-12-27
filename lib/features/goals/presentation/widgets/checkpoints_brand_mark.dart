import 'package:material_ui/material_ui.dart';

class CheckpointsBrandMark extends StatelessWidget {
  const CheckpointsBrandMark({
    super.key,
    this.size = 34,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/icon/app_icon_blueprint.png',
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Container(
          decoration: BoxDecoration(
            color: const Color(0xFF18171D),
            borderRadius: BorderRadius.circular(size * 0.24),
          ),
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
