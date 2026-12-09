import 'package:flutter/material.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.compact = false, this.light = false});

  final bool compact;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 38 : 46,
          height: compact ? 38 : 46,
          decoration: BoxDecoration(
            color: light ? Colors.white : scheme.primary,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Icon(
            Icons.terrain_outlined,
            color: light ? const Color(0xFF087F5B) : Colors.white,
            size: compact ? 23 : 28,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'SHIKHAR',
              style: TextStyle(
                color: light ? Colors.white : scheme.onSurface,
                fontWeight: FontWeight.w900,
                fontSize: compact ? 18 : 22,
                letterSpacing: 1.6,
                height: 1,
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 5),
              Text(
                'LEARN · PRACTICE · RISE',
                style: TextStyle(
                  color: light ? Colors.white70 : scheme.onSurfaceVariant,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
