import 'package:flutter/material.dart';
import '../core/config/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';

class AppLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final bool showTagline;
  final bool showWordmark;
  final Color? textColor;

  const AppLogo({
    super.key,
    this.iconSize = 36.0,
    this.fontSize = 22.0,
    this.showTagline = true,
    this.showWordmark = true,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryTextColor = textColor ??
        (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: iconSize * 1.45,
          height: iconSize * 1.45,
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (context, error, stackTrace) {
              return CustomPaint(
                size: Size(iconSize * 1.45, iconSize * 1.45),
                painter: const _UniversTreeMarkPainter(),
              );
            },
          ),
        ),
        if (showWordmark) ...[
          AppSpacing.verticalSm,
          Text(
            'UNIVERSTREE',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
              color: primaryTextColor,
            ),
          ),
        ],
        if (showTagline) ...[
          AppSpacing.verticalXs,
          Text(
            AppConstants.appTagline,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: fontSize * 0.5,
              fontWeight: FontWeight.w500,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ],
    );
  }
}

/// Exact proportional vector fallback of the official UniversTree mark
/// (white mortarboard cap + 'U' shield with twin vertical pillars).
class _UniversTreeMarkPainter extends CustomPainter {
  const _UniversTreeMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final w = size.width;
    final h = size.height;

    // 1. Mortarboard diamond top
    final capTop = Path()
      ..moveTo(w * 0.50, h * 0.14)
      ..lineTo(w * 0.88, h * 0.27)
      ..lineTo(w * 0.50, h * 0.35)
      ..lineTo(w * 0.16, h * 0.30)
      ..close();
    canvas.drawPath(capTop, paint);

    // 2. Tassel node & drape on the left
    canvas.drawCircle(Offset(w * 0.16, h * 0.305), w * 0.016, paint);
    final tasselPath = Path()
      ..moveTo(w * 0.155, h * 0.32)
      ..quadraticBezierTo(w * 0.145, h * 0.39, w * 0.165, h * 0.43)
      ..quadraticBezierTo(w * 0.15, h * 0.455, w * 0.125, h * 0.47)
      ..lineTo(w * 0.15, h * 0.46)
      ..lineTo(w * 0.142, h * 0.48)
      ..quadraticBezierTo(w * 0.185, h * 0.44, w * 0.182, h * 0.395)
      ..quadraticBezierTo(w * 0.175, h * 0.355, w * 0.162, h * 0.32)
      ..close();
    canvas.drawPath(tasselPath, paint);

    // 3. Skullcap band beneath mortarboard
    final bandPath = Path()
      ..moveTo(w * 0.35, h * 0.325)
      ..lineTo(w * 0.68, h * 0.31)
      ..lineTo(w * 0.68, h * 0.382)
      ..lineTo(w * 0.35, h * 0.382)
      ..close();
    canvas.drawPath(bandPath, paint);

    // 4. Outer 'U' Shield with twin inner vertical cutouts
    final shieldOuter = Path()
      ..moveTo(w * 0.32, h * 0.395)
      ..lineTo(w * 0.71, h * 0.395)
      ..lineTo(w * 0.71, h * 0.67)
      ..quadraticBezierTo(w * 0.71, h * 0.865, w * 0.515, h * 0.865)
      ..quadraticBezierTo(w * 0.32, h * 0.865, w * 0.32, h * 0.67)
      ..close();

    final leftSlot = Path()
      ..moveTo(w * 0.415, h * 0.46)
      ..lineTo(w * 0.468, h * 0.46)
      ..lineTo(w * 0.468, h * 0.765)
      ..quadraticBezierTo(w * 0.415, h * 0.75, w * 0.415, h * 0.67)
      ..close();

    final rightSlot = Path()
      ..moveTo(w * 0.562, h * 0.46)
      ..lineTo(w * 0.615, h * 0.46)
      ..lineTo(w * 0.615, h * 0.67)
      ..quadraticBezierTo(w * 0.615, h * 0.75, w * 0.562, h * 0.765)
      ..close();

    final finalShield = Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.difference, shieldOuter, leftSlot),
      rightSlot,
    );
    canvas.drawPath(finalShield, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}