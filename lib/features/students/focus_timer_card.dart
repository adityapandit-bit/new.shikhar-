import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/focus/focus_timer_controller.dart';
import '../shared/progress_ring.dart';

class FocusTimerCard extends StatefulWidget {
  const FocusTimerCard({super.key});

  @override
  State<FocusTimerCard> createState() => _FocusTimerCardState();
}

class _FocusTimerCardState extends State<FocusTimerCard> {
  int _lastCompleted = 0;

  @override
  void initState() {
    super.initState();
    _lastCompleted = context.read<FocusTimerController>().completedSessions;
  }

  @override
  Widget build(BuildContext context) {
    final timer = context.watch<FocusTimerController>();
    final scheme = Theme.of(context).colorScheme;
    if (timer.completedSessions > _lastCompleted) {
      _lastCompleted = timer.completedSessions;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Focus session complete. ${timer.selectedMinutes} minutes added to your progress.')),
        );
      });
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: [BoxShadow(color: scheme.shadow.withValues(alpha: 0.035), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: scheme.tertiaryContainer, borderRadius: BorderRadius.circular(11)),
                child: Icon(Icons.timer_outlined, size: 19, color: scheme.onTertiaryContainer),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Focus session', style: Theme.of(context).textTheme.titleMedium),
                    Text('One task. No distractions.', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 330;
              final ring = ProgressRing(
                progress: timer.progress,
                size: compact ? 104 : 116,
                strokeWidth: 8,
                color: scheme.primary,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(timer.displayTime, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.8)),
                    Text(timer.isRunning ? 'STAY WITH IT' : timer.remainingSeconds == 0 ? 'COMPLETE' : 'READY', style: TextStyle(fontSize: 9, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
                  ],
                ),
              );
              final controls = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 25, label: Text('25 min')),
                      ButtonSegment(value: 50, label: Text('50 min')),
                    ],
                    selected: {timer.selectedMinutes},
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(visualDensity: VisualDensity.compact),
                    onSelectionChanged: timer.isRunning || timer.isCompleting ? null : (selection) => timer.selectDuration(selection.first),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: timer.isCompleting ? null : timer.toggle,
                    icon: Icon(timer.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    label: Text(timer.isRunning ? 'Pause' : timer.remainingSeconds == 0 ? 'Start again' : 'Start focus'),
                  ),
                  TextButton.icon(
                    onPressed: timer.isRunning || timer.isCompleting ? null : timer.reset,
                    icon: const Icon(Icons.restart_alt, size: 17),
                    label: const Text('Reset'),
                  ),
                ],
              );
              if (compact) {
                return Column(
                  children: [ring, const SizedBox(height: 16), controls],
                );
              }
              return Row(
                children: [
                  ring,
                  const SizedBox(width: 18),
                  Expanded(child: controls),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
