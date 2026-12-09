import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.compact = false, this.light = false});

  final bool compact;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = compact ? 38.0 : 46.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: light ? Colors.white : scheme.primary,
            borderRadius: BorderRadius.circular(compact ? 12 : 14),
            boxShadow: [
              BoxShadow(
                color: (light ? AppColors.emerald : scheme.primary).withValues(alpha: 0.24),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: EdgeInsets.all(compact ? 5 : 6),
            child: Image.asset('assets/brand/app_icon.png', fit: BoxFit.contain),
          ),
        ),
        const SizedBox(width: 11),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'SHIKHAR',
              style: TextStyle(
                color: light ? Colors.white : scheme.onSurface,
                fontWeight: FontWeight.w900,
                fontSize: compact ? 17 : 21,
                letterSpacing: 1.5,
                height: 1,
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 5),
              Text(
                'LEARN · PRACTICE · RISE',
                style: TextStyle(
                  color: light ? Colors.white70 : scheme.onSurfaceVariant,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.35,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
