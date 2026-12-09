import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../shared/brand_mark.dart';
import 'session_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isSignUp = false;
  bool _obscure = true;
  bool _showAuth = true;
  UserRole _role = UserRole.student;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final session = context.read<SessionController>();
    final success = _isSignUp
        ? await session.signUp(
            fullName: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
            role: _role,
          )
        : await session.signIn(_emailController.text, _passwordController.text);
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(session.error ?? 'Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final story = _StoryPanel(wide: wide);
                  final form = _AuthForm(
                    formKey: _formKey,
                    isSignUp: _isSignUp,
                    obscure: _obscure,
                    role: _role,
                    busy: session.isBusy,
                    nameController: _nameController,
                    emailController: _emailController,
                    passwordController: _passwordController,
                    confirmController: _confirmController,
                    onToggleObscure: () => setState(() => _obscure = !_obscure),
                    onToggleMode: () => setState(() {
                      _isSignUp = !_isSignUp;
                      session.error = null;
                    }),
                    onRoleChanged: (role) => setState(() => _role = role),
                    onSubmit: _submit,
                    onDemo: session.isBusy ? null : () => session.continueOffline(),
                  );
                  if (wide) {
                    return Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(child: story),
                            const SizedBox(width: 48),
                            SizedBox(
                              width: 400,
                              child: _showAuth
                                  ? form
                                  : _GuestEntry(onStart: () => session.continueOffline(), onSignIn: () => setState(() => _showAuth = true)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => setState(() => _showAuth = !_showAuth),
                          child: Text(_showAuth ? 'Just browsing? Continue as a guest' : 'Create a profile or sign in instead'),
                        ),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _MobileIntro(),
                      const SizedBox(height: 28),
                      if (_showAuth) SizedBox(width: 430, child: form) else _GuestEntry(onStart: () => session.continueOffline()),
                      const SizedBox(height: 14),
                      Center(
                        child: TextButton(
                          onPressed: () => setState(() => _showAuth = !_showAuth),
                          child: Text(_showAuth ? 'Just browsing? Continue as a guest' : 'Create a profile or sign in instead'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileIntro extends StatelessWidget {
  const _MobileIntro();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF064E3B), Color(0xFF087F5B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandMark(light: true, compact: true),
          const SizedBox(height: 22),
          const Text('Your next chapter starts here.', style: TextStyle(color: Colors.white, fontSize: 25, height: 1.15, fontWeight: FontWeight.w900, letterSpacing: -0.7)),
          const SizedBox(height: 9),
          Text('CBSE 6–10 and NDA · Notes, practice and progress in one focused place.', style: TextStyle(color: Colors.white.withValues(alpha: 0.78), height: 1.45)),
        ],
      ),
    );
  }
}

class _GuestEntry extends StatelessWidget {
  const _GuestEntry({required this.onStart, this.onSignIn});

  final VoidCallback onStart;
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(28), border: Border.all(color: scheme.outlineVariant)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.waving_hand_outlined, size: 36, color: AppColors.emerald),
          const SizedBox(height: 18),
          Text('Come in and explore', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Text('Start with a guest profile. Pick your class, read notes and try a practice test—no form, no password.', style: TextStyle(color: scheme.onSurfaceVariant, height: 1.55)),
          const SizedBox(height: 26),
          FilledButton.icon(onPressed: onStart, icon: const Icon(Icons.arrow_forward), label: const Text('Start learning')),
          const SizedBox(height: 10),
                  Text('Guest progress stays in this browser or on this device.', textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
          if (onSignIn != null) TextButton(onPressed: onSignIn, child: const Text('I already have a profile')),
        ],
      ),
    );
  }
}

class _StoryPanel extends StatelessWidget {
  const _StoryPanel({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(wide ? 46 : 28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF087F5B), Color(0xFF10B981)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF047857).withValues(alpha: 0.25),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandMark(light: true),
          const SizedBox(height: 46),
          Text(
            'Your climb starts\nwith one lesson.',
            style: TextStyle(
              color: Colors.white,
              fontSize: wide ? 44 : 32,
              height: 1.08,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.4,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'CBSE Classes 6–10 and NDA preparation, designed for focused Indian students.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 16, height: 1.55),
          ),
          const SizedBox(height: 32),
          const _Feature(icon: Icons.book_outlined, title: 'Offline notes', detail: 'Chapter packs bundled with the app'),
          const _Feature(icon: Icons.quiz_outlined, title: 'Timed practice', detail: 'MCQs with clear explanations'),
          const _Feature(icon: Icons.trending_up_outlined, title: 'Visible progress', detail: 'Accuracy, streaks and subject insights'),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Text(
                  'Local-first · No account server',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.title, required this.detail});

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
              const SizedBox(height: 3),
              Text(detail, style: TextStyle(color: Colors.white.withValues(alpha: 0.68), fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuthForm extends StatelessWidget {
  const _AuthForm({
    required this.formKey,
    required this.isSignUp,
    required this.obscure,
    required this.role,
    required this.busy,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmController,
    required this.onToggleObscure,
    required this.onToggleMode,
    required this.onRoleChanged,
    required this.onSubmit,
    required this.onDemo,
  });

  final GlobalKey<FormState> formKey;
  final bool isSignUp;
  final bool obscure;
  final UserRole role;
  final bool busy;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmController;
  final VoidCallback onToggleObscure;
  final VoidCallback onToggleMode;
  final ValueChanged<UserRole> onRoleChanged;
  final VoidCallback onSubmit;
  final VoidCallback? onDemo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isSignUp ? 'Create your local profile' : 'Welcome back',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.8),
          ),
          const SizedBox(height: 8),
          Text(
            isSignUp
                ? 'Your profile and learning data stay on this device.'
                : 'Sign in to continue your SHIKHAR journey.',
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5),
          ),
          const SizedBox(height: 26),
          if (isSignUp) ...[
            TextFormField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
              validator: (value) => (value?.trim().length ?? 0) < 2 ? 'Enter your full name.' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<UserRole>(
              value: role,
              decoration: const InputDecoration(labelText: 'I am joining as', prefixIcon: Icon(Icons.badge_outlined)),
              items: const [
                DropdownMenuItem(value: UserRole.student, child: Text('Student')),
                DropdownMenuItem(value: UserRole.teacher, child: Text('Teacher')),
                DropdownMenuItem(value: UserRole.admin, child: Text('Admin / content manager')),
              ],
              onChanged: busy ? null : (value) => value == null ? null : onRoleChanged(value),
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
            validator: (value) {
              final email = value?.trim() ?? '';
              if (!email.contains('@') || !email.contains('.')) return 'Enter a valid email address.';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: passwordController,
            obscureText: obscure,
            autofillHints: [isSignUp ? AutofillHints.newPassword : AutofillHints.password],
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: onToggleObscure,
                icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              ),
            ),
            validator: (value) => (value?.length ?? 0) < 6 ? 'Use at least 6 characters.' : null,
          ),
          if (isSignUp) ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: confirmController,
              obscureText: obscure,
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                prefixIcon: Icon(Icons.lock_reset_outlined),
              ),
              validator: (value) => value != passwordController.text ? 'Passwords do not match.' : null,
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            onPressed: busy ? null : onSubmit,
            child: busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(isSignUp ? 'Create profile' : 'Sign in'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: busy ? null : onToggleMode,
            child: Text(isSignUp ? 'Already have a profile? Sign in' : 'New here? Create a local profile'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Divider(color: scheme.outlineVariant)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('or', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
              ),
              Expanded(child: Divider(color: scheme.outlineVariant)),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onDemo,
            icon: const Icon(Icons.explore_outlined),
            label: const Text('Explore in demo mode'),
          ),
          const SizedBox(height: 16),
          Text(
            'Demo mode uses a temporary student profile. Create a local profile to save your place between sessions.',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11, height: 1.45),
          ),
        ],
      ),
    );
  }
}
