import 'package:flutter/material.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:provider/provider.dart';

/// Explains what is lost, confirms who the user is and deletes the account.
/// Closes with `true` once it is deleted.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key, this.isInCentre = false});

  /// They teach or manage a training centre, which only the website can hand
  /// over to someone.
  final bool isInCentre;

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final _password = TextEditingController();
  late final bool _hasPassword =
      context.read<AuthProvider>().currentUser?.hasPassword ?? true;
  bool _deleting = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_deleting) return;
    if (_hasPassword && _password.text.isEmpty) {
      setState(() => _error = 'Enter your password.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _deleting = true;
      _error = null;
    });
    String? error;
    try {
      await context
          .read<AuthProvider>()
          .deleteAccount(password: _hasPassword ? _password.text : null);
      if (mounted) Navigator.pop(context, true);
      return;
    } on CancelledFailure {
      error = null;
    } on UnauthorizedFailure {
      error = _hasPassword
          ? 'Wrong password.'
          : 'Choose the Google account you are signed in with.';
    } on NetworkFailure {
      error = 'Could not reach the server. Check your connection.';
    } catch (e) {
      debugPrint('DeleteAccountDialog - error: $e');
      error = 'Your account could not be deleted. Try again later.';
    }
    if (!mounted) return;
    setState(() {
      _deleting = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.theme.textTheme;
    return PopScope(
      canPop: !_deleting,
      child: AlertDialog(
        scrollable: true,
        icon: const Icon(Icons.delete_forever_rounded,
            color: AppTheme.errorColor),
        title: const Text('Delete your account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('This permanently deletes your profile, XP, badges, '
                'missions and learning path. It cannot be undone.'),
            if (widget.isInCentre) ...[
              const SizedBox(height: 12),
              Text(
                  'You belong to a training centre as a teacher. Delete your '
                  'account on the Codingo website instead to choose who takes '
                  'over. If nobody is left, its classes are deleted after 30 '
                  'days.',
                  style: textTheme.bodyMedium
                      ?.copyWith(color: AppTheme.errorColor)),
            ],
            const SizedBox(height: 16),
            if (_hasPassword)
              AuthTextField(
                controller: _password,
                hint: 'Password',
                icon: Icons.lock_outline_rounded,
                obscure: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
              )
            else
              Text('To confirm, choose your Google account in the next step.',
                  style: textTheme.bodyMedium),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: textTheme.bodyMedium
                      ?.copyWith(color: AppTheme.errorColor)),
            ],
            if (_deleting) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _deleting ? null : () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: _deleting ? null : _delete,
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: Text(_deleting ? 'Deleting…' : 'Delete'),
          ),
        ],
      ),
    );
  }
}
