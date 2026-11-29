import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/i18n/error_text.dart';
import '../../../core/network/api_result.dart';
import '../../../core/providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/chat.dart';

/// Why an answer is being reported. [wire] is what the reviewer reads.
enum ReportReason {
  harmful('offensive or harmful'),
  wrong('wrong information'),
  other('other problem');

  const ReportReason(this.wire);
  final String wire;
}

/// Flags an AI answer for human review (required by Google Play for apps that
/// show AI-generated content).
class ReportAnswerButton extends ConsumerWidget {
  const ReportAnswerButton({super.key, required this.message});
  final ChatMessage message;

  Future<void> _report(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(chatRepositoryProvider);
    final reason = await showModalBottomSheet<ReportReason>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(l.reportAnswerTitle, style: Theme.of(ctx).textTheme.titleLarge),
            ),
            for (final (reason, icon, label) in [
              (ReportReason.harmful, Icons.warning_amber_rounded, l.reportHarmful),
              (ReportReason.wrong, Icons.error_outline_rounded, l.reportWrong),
              (ReportReason.other, Icons.more_horiz_rounded, l.reportOther),
            ])
              ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.of(ctx).pop(reason)),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
    if (reason == null) return;
    final result = await repository.report(message, reason.wire);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(switch (result) {
          Ok<void>() => l.reportSent,
          Err<void>() => errorText(l, result),
        }),
      ));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
        visualDensity: VisualDensity.compact,
        tooltip: AppLocalizations.of(context).reportAnswer,
        icon: const Icon(Icons.flag_outlined, size: 18),
        onPressed: () => _report(context, ref),
      );
}
