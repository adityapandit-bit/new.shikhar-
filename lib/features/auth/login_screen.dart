import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
          )
        : await session.signIn(_emailController.text, _passwordController.text);
    if (!mounted) return;
    if (success && _isSignUp && session.emailConfirmationSent) {
      setState(() {
        _isSignUp = false;
        _passwordController.clear();
        _confirmController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check your email to verify your account, then wait for admin approval.')),
      );
    } else if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(session.error ?? 'Please try again.')),
      );
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email address first.')),
      );
      return;
    }
    final session = context.read<SessionController>();
    final sent = await session.sendPasswordResetEmail(email);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(sent
            ? 'If an account exists for this email, a password reset link is on its way.'
            : session.error ?? 'Could not send the reset email.'),
      ),
    );
  }

  Future<void> _resend() async {
    final session = context.read<SessionController>();
    final sent = await session.resendConfirmation(_emailController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(sent ? 'Verification email sent.' : session.error ?? 'Could not resend the email.')),
    );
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
                  final form = _AuthForm(
                    formKey: _formKey,
                    isSignUp: _isSignUp,
                    obscure: _obscure,
                    busy: session.isBusy,
                    nameController: _nameController,
                    emailController: _emailController,
                    passwordController: _passwordController,
                    confirmController: _confirmController,
                    confirmationSent: session.emailConfirmationSent,
                    onToggleObscure: () => setState(() => _obscure = !_obscure),
                    onToggleMode: () => setState(() {
                      _isSignUp = !_isSignUp;
                      session.error = null;
                    }),
                    onSubmit: _submit,
                    onResend: _resend,
                    onForgotPassword: _forgotPassword,
                  );
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Expanded(child: _StoryPanel()),
                        const SizedBox(width: 48),
                        SizedBox(width: 420, child: form),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _MobileIntro(),
                      const SizedBox(height: 28),
                      form,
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
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF064E3B), Color(0xFF087F5B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandMark(light: true, compact: true),
          const SizedBox(height: 22),
          const Text('Your next chapter starts here.', style: TextStyle(color: Colors.white, fontSize: 25, height: 1.15, fontWeight: FontWeight.w900, letterSpacing: -0.7)),
          const SizedBox(height: 9),
          Text('Verified accounts, approved classes, notes, practice and progress in one focused place.', style: TextStyle(color: Colors.white.withValues(alpha: 0.78), height: 1.45)),
        ],
      ),
    );
  }
}

class _StoryPanel extends StatelessWidget {
  const _StoryPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(46),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF087F5B), Color(0xFF10B981)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [BoxShadow(color: const Color(0xFF047857).withValues(alpha: 0.25), blurRadius: 40, offset: const Offset(0, 20))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandMark(light: true),
          const SizedBox(height: 46),
          const Text(
            'Your climb starts\nwith one lesson.',
            style: TextStyle(color: Colors.white, fontSize: 44, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -1.4),
          ),
          const SizedBox(height: 18),
          Text(
            'CBSE Classes 6–10, NDA and senior-secondary programmes, designed for focused Indian students.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 16, height: 1.55),
          ),
          const SizedBox(height: 32),
          const _Feature(icon: Icons.verified_user_outlined, title: 'Approved access', detail: 'Admin-approved accounts and class assignment'),
          const _Feature(icon: Icons.cloud_done_outlined, title: 'Synced progress', detail: 'Local-first resilience with Supabase backup'),
          const _Feature(icon: Icons.auto_awesome_outlined, title: 'AI study helper', detail: 'OpenAI-powered help grounded in your syllabus'),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Text('Secure sign-in · Database-enforced class access', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12, fontWeight: FontWeight.w700)),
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
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(13)),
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
    required this.busy,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmController,
    required this.confirmationSent,
    required this.onToggleObscure,
    required this.onToggleMode,
    required this.onSubmit,
    required this.onResend,
    required this.onForgotPassword,
  });

  final GlobalKey<FormState> formKey;
  final bool isSignUp;
  final bool obscure;
  final bool busy;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmController;
  final bool confirmationSent;
  final VoidCallback onToggleObscure;
  final VoidCallback onToggleMode;
  final VoidCallback onSubmit;
  final VoidCallback onResend;
  final VoidCallback onForgotPassword;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isSignUp ? 'Create your student account' : 'Welcome back',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.8),
          ),
          const SizedBox(height: 8),
          Text(
            isSignUp
                ? 'Verify your email, then an administrator will approve your account and assign your class.'
                : 'Sign in to continue your SHIKHAR journey.',
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5),
          ),
          const SizedBox(height: 22),
          if (confirmationSent) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Verification email sent', style: TextStyle(fontWeight: FontWeight.w800, color: scheme.onPrimaryContainer)),
                  const SizedBox(height: 4),
                  Text('Open the link in your email before signing in. Resend it if it does not arrive.', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                  TextButton(onPressed: busy ? null : onResend, child: const Text('Resend verification email')),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],
          if (isSignUp) ...[
            TextFormField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
              validator: (value) => (value?.trim().length ?? 0) < 2 ? 'Enter your full name.' : null,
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
          if (!isSignUp)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: busy ? null : onForgotPassword,
                child: const Text('Forgot password?'),
              ),
            ),
          if (isSignUp) ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: confirmController,
              obscureText: obscure,
              decoration: const InputDecoration(labelText: 'Confirm password', prefixIcon: Icon(Icons.lock_reset_outlined)),
              validator: (value) => value != passwordController.text ? 'Passwords do not match.' : null,
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            onPressed: busy ? null : onSubmit,
            child: busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(isSignUp ? 'Create account' : 'Sign in'),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: busy ? null : onToggleMode,
            child: Text(isSignUp ? 'Already verified? Sign in' : 'New here? Create an account'),
          ),
          const SizedBox(height: 14),
          Text(
            'Student sign-up is open to everyone. Admin and teacher accounts are provisioned by SHIKHAR.',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11, height: 1.45),
          ),
        ],
      ),
    );
  }
}
