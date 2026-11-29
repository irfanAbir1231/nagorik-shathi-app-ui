import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/i18n/error_text.dart';
import '../../../core/network/api_result.dart';
import '../../../core/ui/ui.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/auth_controller.dart';
import '../domain/email.dart';
import 'auth_widgets.dart';

/// Create an account with an email address: name, email and password, then
/// "check your email" for the confirmation link.
class EmailRegisterScreen extends ConsumerStatefulWidget {
  const EmailRegisterScreen({super.key});

  @override
  ConsumerState<EmailRegisterScreen> createState() => _EmailRegisterScreenState();
}

class _EmailRegisterScreenState extends ConsumerState<EmailRegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _again = TextEditingController();
  bool _busy = false;

  /// The address the link went to; set once the account is created.
  String? _sentTo;
  String? _error;
  String? _requestId;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _submit(AppLocalizations l) async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final email = _email.text.trim();
    final result = await ref.read(authControllerProvider.notifier).registerEmail(
          email: email,
          password: _password.text,
          name: _name.text,
          language: Localizations.localeOf(context).languageCode,
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (result) {
        case Ok<void>():
          _sentTo = email;
        case Err<void>():
          _error = errorText(l, result);
          _requestId = result.requestId;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sentTo = _sentTo;

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const AppBarBackdrop(),
        actions: const [Padding(padding: EdgeInsets.only(right: 12), child: LanguageSwitch())],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IllustratedBadge(
                    icon: sentTo == null ? Icons.person_add_alt_1_rounded : Icons.mark_email_unread_rounded,
                    color: AppColors.primary,
                    size: 84,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  sentTo == null ? l.registerTitle : l.checkEmailTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(color: AppColors.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  sentTo == null ? l.emailRegisterSubtitle : l.checkEmailBody(sentTo),
                  style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                if (sentTo == null)
                  _fields(l)
                else
                  FilledButton(onPressed: () => context.go('/login'), child: Text(l.backToSignIn)),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  AuthErrorBox(message: _error!, requestId: _requestId),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fields(AppLocalizations l) {
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l.nameLabel, prefixIcon: const Icon(Icons.badge_outlined)),
            validator: (v) => (v == null || v.trim().length < 2) ? l.errName : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l.emailLabel, prefixIcon: const Icon(Icons.mail_outline_rounded)),
            validator: (v) => isValidEmail(v ?? '') ? null : l.errEmail,
          ),
          const SizedBox(height: 14),
          SecretField(
            controller: _password,
            label: l.passwordLabel,
            textInputAction: TextInputAction.next,
            validator: (v) => (v == null || v.length < minPasswordLength) ? l.errPassword : null,
          ),
          const SizedBox(height: 14),
          SecretField(
            controller: _again,
            label: l.confirmPasswordLabel,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(l),
            validator: (v) => v != _password.text ? l.passwordMismatch : null,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : () => _submit(l),
            child: _busy
                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Text(l.finishRegister),
          ),
        ]),
      ),
    );
  }
}
