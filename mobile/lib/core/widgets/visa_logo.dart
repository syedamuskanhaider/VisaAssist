import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Displays the custom Visa Assist maroon-and-white logo extracted into assets.
class VisaLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final bool lightText;

  const VisaLogo({
    super.key,
    this.size = 44,
    this.showWordmark = false,
    this.lightText = false,
  });

  @override
  Widget build(BuildContext context) {
    final badge = ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.asset(
        'assets/images/visa_assist_logo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppTheme.maroon,
            borderRadius: BorderRadius.circular(size * 0.22),
            border: Border.all(color: AppTheme.white, width: 1.5),
          ),
          child: Icon(
            Icons.verified_user_rounded,
            color: AppTheme.white,
            size: size * 0.56,
          ),
        ),
      ),
    );

    if (!showWordmark) return badge;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Visa Assist',
              style: TextStyle(
                fontSize: size * 0.42,
                fontWeight: FontWeight.w800,
                color: lightText ? AppTheme.white : AppTheme.maroonDark,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              'EU Consultancy & AI Portal',
              style: TextStyle(
                fontSize: size * 0.22,
                fontWeight: FontWeight.w500,
                color: lightText
                    ? AppTheme.white.withValues(alpha: 0.85)
                    : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
