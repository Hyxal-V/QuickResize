import 'package:material_ui/material_ui.dart';
import 'package:quickresize/styles/colors.dart';

class DottedBackground extends StatelessWidget {
  final Widget child;
  final Color backgroundColor;
  final Color dotColor;
  final double dotRadius;
  final double spacing;

  const DottedBackground({
    super.key,
    required this.child,
    this.backgroundColor = AppColors.backgroud,
    this.dotColor = AppColors.dotColor,
    this.dotRadius = 1.5,
    this.spacing = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      child: CustomPaint(
        painter: _DotGridPainter(
          dotColor: dotColor,
          dotRadius: dotRadius,
          spacing: spacing,
        ),
        child: child,
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  final Color dotColor;
  final double dotRadius;
  final double spacing;

  _DotGridPainter({
    required this.dotColor,
    required this.dotRadius,
    required this.spacing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;

    for (double x = spacing / 2; x < size.width; x += spacing) {
      for (double y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), dotRadius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) {
    return oldDelegate.dotColor != dotColor ||
        oldDelegate.dotRadius != dotRadius ||
        oldDelegate.spacing != spacing;
  }
}