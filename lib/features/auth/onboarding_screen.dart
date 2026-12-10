import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_controller.dart';
import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';
import '../shared/subject_icon.dart';
import 'session_controller.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String? _selectedId;
  bool _saving = false;

  Future<void> _continue() async {
    final programmeId = _selectedId;
    if (programmeId == null) return;
    setState(() => _saving = true);
    final session = context.read<SessionController>();
    final app = context.read<AppController>();
    final curriculum = context.read<CurriculumController>();
    final classLevel = programmeId.startsWith('cbse-') ? int.tryParse(programmeId.split('-').last) : null;
    await session.completeOnboarding(programmeId: programmeId, classLevel: classLevel);
    await app.selectProgramme(programmeId);
    await curriculum.selectProgramme(programmeId);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final curriculum = context.watch<CurriculumController>();
    final programmes = curriculum.manifest?.programmes ?? const <ProgrammeDefinition>[];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose your programme'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => context.read<SessionController>().signOut(),
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'One programme. One focused space.',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -1.2),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'SHIKHAR keeps notes, tests and progress separate for each programme. Teachers can change this later from the profile menu. Students receive their programme from an administrator.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.5),
                  ),
                  const SizedBox(height: 30),
                  if (programmes.isEmpty)
                    const Center(child: CircularProgressIndicator())
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 900 ? 3 : constraints.maxWidth >= 600 ? 2 : 1;
                        final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: programmes
                              .map((programme) => SizedBox(
                                    width: width,
                                    child: _ProgrammeCard(
                                      programme: programme,
                                      selected: _selectedId == programme.id,
                                      onTap: _saving ? null : () => setState(() => _selectedId = programme.id),
                                    ),
                                  ))
                              .toList(),
                        );
                      },
                    ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _selectedId == null || _saving ? null : _continue,
                      child: _saving
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Start learning'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgrammeCard extends StatelessWidget {
  const _ProgrammeCard({required this.programme, required this.selected, required this.onTap});

  final ProgrammeDefinition programme;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = parseColor(programme.accent);
    return Material(
      color: selected ? scheme.primaryContainer : scheme.surfaceContainerHighest.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(15)),
                    child: Icon(programme.id == 'nda' ? Icons.shield_outlined : Icons.school_outlined, color: accent),
                  ),
                  const Spacer(),
                  Icon(
                    selected ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: selected ? scheme.primary : scheme.outlineVariant,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(programme.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(programme.subtitle, style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4)),
              const SizedBox(height: 18),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: programme.id == 'nda'
                    ? const [Text('Maths', style: TextStyle(fontSize: 12)), Text('GAT', style: TextStyle(fontSize: 12)), Text('5 mock sets', style: TextStyle(fontSize: 12))]
                    : const [Text('5 subjects', style: TextStyle(fontSize: 12)), Text('20 MCQs / subject', style: TextStyle(fontSize: 12)), Text('Offline', style: TextStyle(fontSize: 12))],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
