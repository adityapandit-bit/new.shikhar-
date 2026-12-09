import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/web/pwa_install_controller.dart';

class PwaInstallPrompt extends StatefulWidget {
  const PwaInstallPrompt({super.key, required this.child});

  final Widget child;

  @override
  State<PwaInstallPrompt> createState() => _PwaInstallPromptState();
}

class _PwaInstallPromptState extends State<PwaInstallPrompt> {
  bool _presented = false;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PwaInstallController>();
    if (!controller.canInstall) {
      _presented = false;
    } else if (!_presented) {
      _presented = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && controller.canInstall) {
          _showInstallSheet(context, controller);
        }
      });
    }
    return Stack(children: [widget.child]);
  }

  Future<void> _showInstallSheet(BuildContext context, PwaInstallController controller) {
    final scheme = Theme.of(context).colorScheme;
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.terrain_outlined, color: Colors.white, size: 38),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Install SHIKHAR',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.6),
              ),
              const SizedBox(height: 8),
              Text(
                'Open SHIKHAR from your home screen—fast, full-screen and ready offline. No APK needed.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5),
              ),
              const SizedBox(height: 20),
              const _Benefit(icon: Icons.bolt_outlined, text: 'One tap to open'),
              const _Benefit(icon: Icons.wifi_off_outlined, text: 'Offline access after first load'),
              const _Benefit(icon: Icons.auto_awesome_outlined, text: 'Updates happen automatically'),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: controller.isBusy
                    ? null
                    : () async {
                        final installed = await controller.install();
                        if (!sheetContext.mounted) return;
                        Navigator.pop(sheetContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(installed ? 'SHIKHAR installed. Open it from your home screen.' : 'Install cancelled. You can try again from Settings.'),
                          ),
                        );
                      },
                icon: controller.isBusy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.download_outlined),
                label: Text(controller.isBusy ? 'Installing…' : 'Install now'),
              ),
              TextButton(
                onPressed: controller.isBusy ? null : () {
                  controller.dismiss();
                  Navigator.pop(sheetContext);
                },
                child: const Text('Not now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Icon(icon, size: 19, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
