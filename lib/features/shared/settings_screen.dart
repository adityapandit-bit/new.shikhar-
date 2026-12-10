import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/curriculum/curriculum_controller.dart';
import '../../core/data/app_controller.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/file_export.dart';
import '../../core/utils/pdf_exporter.dart';
import '../../core/updates/app_update_controller.dart';
import '../../core/web/pwa_install_controller.dart';
import '../auth/session_controller.dart';
import 'brand_mark.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final app = context.watch<AppController>();
    final theme = context.watch<ThemeController>();
    final programme = context.watch<CurriculumController>().programme;
    final install = context.watch<PwaInstallController>();
    final update = context.watch<AppUpdateController>();
    final profile = session.profile;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [scheme.primaryContainer, scheme.surface]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: scheme.primary,
                  child: Text(
                    (profile?.fullName.isNotEmpty ?? false) ? profile!.fullName[0].toUpperCase() : 'S',
                    style: TextStyle(color: scheme.onPrimary, fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile?.fullName ?? 'Learner', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 3),
                      Text(profile?.email ?? '', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                      const SizedBox(height: 6),
                      Text(_roleLabel(profile?.role), style: TextStyle(color: scheme.primary, fontSize: 11, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                IconButton(tooltip: 'Edit name', onPressed: () => _editName(context), icon: const Icon(Icons.edit_outlined)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (kIsWeb) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [Icon(Icons.add_to_home_screen_outlined, color: scheme.primary), const SizedBox(width: 10), Text('Use SHIKHAR like an app', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))]),
                  const SizedBox(height: 10),
                  const Text('Install directly from your browser. No APK, no repeated downloads and no update pop-ups.', style: TextStyle(height: 1.5)),
                  if (install.isAvailable) ...[
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: install.isBusy ? null : () => _installPwa(context),
                      icon: const Icon(Icons.download_outlined),
                      label: Text(install.isBusy ? 'Installing…' : 'Install SHIKHAR'),
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    const Text('Android: Chrome menu → Install app\n\niPhone: Safari Share → Add to Home Screen', style: TextStyle(height: 1.6)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
          if (update.isSupported)
            _SettingsSection(
              title: 'App updates',
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: update.isChecking
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.system_update_alt_outlined),
                  title: Text(update.availableUpdate == null ? 'Check for updates' : 'SHIKHAR ${update.availableUpdate!.version} available'),
                  subtitle: Text(
                    update.isChecking
                        ? 'Checking GitHub for the latest release…'
                        : update.availableUpdate != null
                            ? 'Tap to download and install inside the app'
                            : update.error ??
                                (update.lastCheckedAt == null
                                    ? 'Installed version ${update.currentVersion}'
                                    : 'Version ${update.currentVersion} · checked ${DateFormat('d MMM, h:mm a').format(update.lastCheckedAt!)}'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: update.isChecking || update.isDownloading || update.isInstalling ? null : () => _checkOrInstallUpdate(context),
                ),
              ],
            ),
          if (update.isSupported) const SizedBox(height: 18),
          _SettingsSection(
            title: 'Programme',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.school_outlined),
                title: Text(programme?.title ?? 'No class assigned'),
                subtitle: Text(profile?.isTeacher == true ? (programme?.subtitle ?? 'Choose a programme to begin') : 'Your class is assigned and verified by an administrator.'),
                trailing: profile?.isTeacher == true ? const Icon(Icons.chevron_right) : const Icon(Icons.verified_user_outlined, size: 18),
                onTap: profile?.isTeacher == true ? () => _changeProgramme(context) : null,
              ),
            ],
          ),
          const SizedBox(height: 18),
          _SettingsSection(
            title: 'Daily study goal',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.track_changes_outlined),
                title: const Text('Minutes per day'),
                subtitle: Text('${app.dailyGoalMinutes} minutes · adjust this anytime'),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [15, 30, 45, 60, 90].map((minutes) {
                  return ChoiceChip(
                    label: Text('$minutes min'),
                    selected: app.dailyGoalMinutes == minutes,
                    onSelected: (_) => app.setDailyGoalMinutes(minutes),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],
          ),
          const SizedBox(height: 18),
          _SettingsSection(
            title: 'Appearance',
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final cards = [
                    _ThemePreviewCard(mode: ThemeMode.system, title: 'System', subtitle: 'Automatic', selected: theme.mode == ThemeMode.system, onTap: () => theme.setMode(ThemeMode.system)),
                    _ThemePreviewCard(mode: ThemeMode.light, title: 'Light', subtitle: 'Fresh & clear', selected: theme.mode == ThemeMode.light, onTap: () => theme.setMode(ThemeMode.light)),
                    _ThemePreviewCard(mode: ThemeMode.dark, title: 'Dark', subtitle: 'Easy on eyes', selected: theme.mode == ThemeMode.dark, onTap: () => theme.setMode(ThemeMode.dark)),
                  ];
                  if (constraints.maxWidth < 520) {
                    return Column(
                      children: cards.map((card) => Padding(padding: const EdgeInsets.only(bottom: 8), child: card)).toList(),
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: cards.map((card) => Expanded(child: Padding(padding: const EdgeInsets.only(right: 8), child: card))).toList(),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
          const SizedBox(height: 18),
          _SettingsSection(
            title: 'Account',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.password_outlined),
                title: const Text('Change password'),
                subtitle: Text(session.isOffline ? 'Connect to the internet to change your password' : 'Update your Supabase account password'),
                trailing: const Icon(Icons.chevron_right),
                onTap: session.isOffline ? null : () => _changePassword(context),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.logout_outlined),
                title: const Text('Sign out'),
                onTap: () async {
                  await context.read<SessionController>().signOut();
                  if (context.mounted) Navigator.popUntil(context, (route) => route.isFirst);
                },
              ),
            ],
          ),
          const SizedBox(height: 18),
          _SettingsSection(
            title: 'Data & privacy',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('Export progress report'),
                subtitle: const Text('Create a shareable PDF'),
                onTap: () => _exportProgress(context),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.download_outlined),
                title: const Text('Download backup JSON'),
                subtitle: const Text('Save progress, chapters and resources'),
                onTap: () => _downloadBackup(context, app),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.delete_sweep_outlined, color: scheme.error),
                title: const Text('Reset my progress'),
                subtitle: const Text('Remove test attempts and chapter completion'),
                onTap: () => _resetProgress(context),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.dangerous_outlined, color: scheme.error),
                title: Text('Erase all local data', style: TextStyle(color: scheme.error, fontWeight: FontWeight.w800)),
                subtitle: const Text('Clear cached profiles, progress, resources and whiteboards from this device'),
                onTap: () => _eraseAllData(context),
              ),
            ],
          ),
          const SizedBox(height: 26),
          const Center(child: BrandMark(compact: true)),
          const SizedBox(height: 10),
          Text(
            'Version 1.5.0 · Supabase secured · OpenAI assisted',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
          ),
        ],
      ),
    );
  }

  String _roleLabel(UserRole? role) {
    switch (role) {
      case UserRole.admin:
        return 'ADMIN / CONTENT MANAGER';
      case UserRole.teacher:
        return 'TEACHER';
      case UserRole.student:
        return 'STUDENT';
      case null:
        return '';
    }
  }

  Future<void> _editName(BuildContext context) async {
    final session = context.read<SessionController>();
    final controller = TextEditingController(text: session.profile?.fullName ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit display name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full name'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (name != null && name.length >= 2) await session.updateDisplayName(name);
  }

  Future<void> _changePassword(BuildContext context) async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final success = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: currentController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current password'),
                validator: (value) => (value?.isEmpty ?? true) ? 'Enter your current password.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: newController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password'),
                validator: (value) => (value?.length ?? 0) < 6 ? 'Use at least 6 characters.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirm new password'),
                validator: (value) => value != newController.text ? 'Passwords do not match.' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) Navigator.pop(dialogContext, true);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (success != true || !context.mounted) return;
    final session = context.read<SessionController>();
    final changed = await session.changePassword(currentPassword: currentController.text, newPassword: newController.text);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(changed ? 'Password updated.' : session.error ?? 'Could not update password.')),
    );
  }

  Future<void> _changeProgramme(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change programme?'),
        content: const Text('Your progress remains saved separately for each programme.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Change')),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<SessionController>().clearProgramme();
      if (context.mounted) Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  Future<void> _checkOrInstallUpdate(BuildContext context) async {
    final controller = context.read<AppUpdateController>();
    if (controller.availableUpdate != null) {
      controller.showAgain();
      return;
    }
    await controller.checkForUpdate(force: true);
    if (!context.mounted) return;
    if (controller.availableUpdate != null) {
      controller.showAgain();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.error ?? 'You are already using the latest version.')),
      );
    }
  }

  Future<void> _installPwa(BuildContext context) async {
    final controller = context.read<PwaInstallController>();
    final installed = await controller.install();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(installed ? 'SHIKHAR installed. Open it from your home screen.' : 'Install cancelled. You can try again from Settings.')),
      );
    }
  }

  Future<void> _exportProgress(BuildContext context) async {
    final app = context.read<AppController>();
    final session = context.read<SessionController>();
    final programme = context.read<CurriculumController>().programme;
    try {
      await PdfExporter.shareProgressReport(
        learnerName: session.profile?.fullName ?? 'SHIKHAR Learner',
        programmeTitle: programme?.title ?? 'SHIKHAR',
        attempts: app.attempts,
        averageAccuracy: app.averageAccuracy,
        streak: app.currentStreak,
      );
    } catch (exception) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not create the report on this device.')));
      }
    }
  }

  Future<void> _downloadBackup(BuildContext context, AppController app) async {
    try {
      await downloadJsonBackup(app.backupData());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup saved to your Downloads folder.')));
      }
    } catch (exception) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save the backup. Please try again.')));
      }
    }
  }

  Future<void> _resetProgress(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset your progress?'),
        content: const Text('This removes your test attempts, completed chapters and focus sessions from this device and Supabase. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset')),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AppController>().clearProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Progress reset.')));
      }
    }
  }

  Future<void> _eraseAllData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Erase all local data?'),
        content: const Text('Every local profile, test attempt, resource and whiteboard will be permanently deleted from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error), onPressed: () => Navigator.pop(context, true), child: const Text('Erase everything')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.clear();
    await context.read<SessionController>().signOut();
    await context.read<AppController>().init();
    await context.read<ThemeController>().init();
    if (context.mounted) Navigator.popUntil(context, (route) => route.isFirst);
  }
}

class _ThemePreviewCard extends StatelessWidget {
  const _ThemePreviewCard({required this.mode, required this.title, required this.subtitle, required this.selected, required this.onTap});

  final ThemeMode mode;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = mode == ThemeMode.dark;
    return Material(
      color: selected ? scheme.primaryContainer.withValues(alpha: 0.45) : scheme.surface,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 1.5 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 52,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF101713) : const Color(0xFFF3F7F3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: dark ? const Color(0xFF26372F) : const Color(0xFFDCE5DE)),
                ),
                child: mode == ThemeMode.system
                    ? Row(
                        children: [
                          Expanded(child: Container(decoration: BoxDecoration(color: const Color(0xFFF3F7F3), borderRadius: BorderRadius.circular(5)))),
                          const SizedBox(width: 3),
                          Expanded(child: Container(decoration: BoxDecoration(color: const Color(0xFF101713), borderRadius: BorderRadius.circular(5)))),
                        ],
                      )
                    : Row(
                        children: [
                          Container(width: 18, height: 34, decoration: BoxDecoration(color: dark ? const Color(0xFF1B2B23) : const Color(0xFF087F5B), borderRadius: BorderRadius.circular(5))),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(height: 5, width: double.infinity, decoration: BoxDecoration(color: dark ? const Color(0xFFD7E6DD) : const Color(0xFF244237), borderRadius: BorderRadius.circular(3))),
                                const SizedBox(height: 4),
                                Container(height: 4, width: 32, decoration: BoxDecoration(color: dark ? const Color(0xFF6C8276) : const Color(0xFF91A69A), borderRadius: BorderRadius.circular(2))),
                                const Spacer(),
                                Container(height: 9, width: double.infinity, decoration: BoxDecoration(color: dark ? const Color(0xFF63D8AE) : const Color(0xFF087F5B), borderRadius: BorderRadius.circular(3))),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(selected ? Icons.check_circle : Icons.circle_outlined, size: 15, color: selected ? scheme.primary : scheme.outline),
                  const SizedBox(width: 5),
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
                ],
              ),
              Text(subtitle, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 9.5)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: scheme.outlineVariant)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: scheme.primary, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
            const SizedBox(height: 6),
            ...children,
          ],
        ),
      ),
    );
  }
}
