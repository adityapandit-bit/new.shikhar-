import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../shared/brand_mark.dart';
import 'session_controller.dart';

class AccessStatusScreen extends StatelessWidget {
  const AccessStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final profile = session.profile;
    final scheme = Theme.of(context).colorScheme;
    final rejected = profile?.approvalStatus == ApprovalStatus.rejected;
    final waitingForClass = profile?.isApproved == true && profile?.assignedClassId == null;
    final title = rejected
        ? 'Your account was not approved'
        : waitingForClass
            ? 'Waiting for your class assignment'
            : 'Your account is pending approval';
    final message = rejected
        ? 'Contact the SHIKHAR administrator if you believe this was a mistake.'
        : waitingForClass
            ? 'An administrator has approved your account. Your class will appear here as soon as it is assigned.'
            : 'Your email is verified. An administrator will review your account and assign your class.';
    final icon = rejected
        ? Icons.cancel_outlined
        : waitingForClass
            ? Icons.class_outlined
            : Icons.hourglass_top_outlined;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandMark(),
                  const SizedBox(height: 34),
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: rejected ? scheme.errorContainer : scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Icon(icon, size: 38, color: rejected ? scheme.onErrorContainer : scheme.onPrimaryContainer),
                  ),
                  const SizedBox(height: 24),
                  Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  Text(message, textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant, height: 1.55)),
                  if (profile?.approvalNote?.isNotEmpty == true) ...[
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: scheme.surfaceContainerHighest.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(16)),
                      child: Text(profile!.approvalNote!, style: const TextStyle(height: 1.45)),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Text(profile?.email ?? '', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                  if (session.isOffline) ...[
                    const SizedBox(height: 10),
                    const Text('You are viewing a saved access status while offline.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11)),
                  ],
                  const SizedBox(height: 26),
                  FilledButton.icon(
                    onPressed: session.isBusy ? null : () => session.refreshProfile(),
                    icon: const Icon(Icons.refresh),
                    label: Text(session.isBusy ? 'Checking…' : 'Refresh status'),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: session.isBusy ? null : () => session.signOut(),
                    icon: const Icon(Icons.logout_outlined),
                    label: const Text('Sign out'),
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
