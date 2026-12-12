import 'package:flutter/material.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:provider/provider.dart';

/// Asks for an email address and sends a password reset link to it. Closes
/// with the address once the link was requested.
class ForgotPasswordDialog extends StatefulWidget {
  const ForgotPasswordDialog({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<ForgotPasswordDialog> {
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sending = false;
  String? _error;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final email = _email.text.trim();
    if (!_emailPattern.hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await context.read<AuthProvider>().sendPasswordReset(email);
      if (mounted) Navigator.pop(context, email);
    } catch (e) {
      debugPrint('ForgotPasswordDialog - error: $e');
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = e is NetworkFailure
            ? 'No internet connection.'
            : 'Could not send the link. Try again later.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      icon: const Icon(Icons.lock_reset_rounded),
      title: const Text('Reset your password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('We will email you a link to choose a new password.'),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            enabled: !_sending,
            autofocus: widget.initialEmail.isEmpty,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              hintText: 'Email',
              errorText: _error,
              errorMaxLines: 3,
              prefixIcon: const Icon(Icons.alternate_email_rounded),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _sending ? null : _send,
          child: Text(_sending ? 'Sending…' : 'Send link'),
        ),
      ],
    );
  }
}
