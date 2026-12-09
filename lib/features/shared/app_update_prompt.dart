import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/updates/app_update_controller.dart';

class AppUpdatePrompt extends StatefulWidget {
  const AppUpdatePrompt({super.key, required this.child});

  final Widget child;

  @override
  State<AppUpdatePrompt> createState() => _AppUpdatePromptState();
}

class _AppUpdatePromptState extends State<AppUpdatePrompt> with WidgetsBindingObserver {
  bool _presented = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<AppUpdateController>().checkForUpdate(force: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppUpdateController>();
    if (!controller.canPrompt) {
      _presented = false;
    } else if (!_presented) {
      _presented = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && controller.canPrompt) {
          _showUpdateDialog(context, controller);
        }
      });
    }
    return widget.child;
  }

  Future<void> _showUpdateDialog(BuildContext context, AppUpdateController controller) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final update = controller.availableUpdate;
          if (update == null) return const SizedBox.shrink();
          final scheme = Theme.of(context).colorScheme;
          final busy = controller.isDownloading || controller.isInstalling;
          return AlertDialog(
            icon: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(17)),
              child: const Icon(Icons.system_update_alt_outlined, color: Colors.white, size: 30),
            ),
            title: Text('SHIKHAR ${update.version} is ready'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Update directly inside the app. No new APK link or manual download needed.'),
                if (update.releaseNotes.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(update.releaseNotes.trim(), maxLines: 4, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                ],
                if (controller.isDownloading) ...[
                  const SizedBox(height: 18),
                  LinearProgressIndicator(value: controller.downloadProgress),
                  const SizedBox(height: 7),
                  Text('${(controller.downloadProgress * 100).round()}% downloaded', style: const TextStyle(fontSize: 12)),
                ],
                if (controller.error != null) ...[
                  const SizedBox(height: 14),
                  Text(controller.error!, style: TextStyle(color: scheme.error, fontSize: 12)),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () {
                  controller.dismiss();
                  Navigator.pop(dialogContext);
                },
                child: const Text('Later'),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final started = await controller.downloadAndInstall();
                        if (started && dialogContext.mounted) Navigator.pop(dialogContext);
                      },
                child: Text(
                  controller.isDownloading
                      ? 'Downloading…'
                      : controller.isInstalling
                          ? 'Opening installer…'
                          : controller.isReady
                              ? 'Install update'
                              : 'Download & install',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
