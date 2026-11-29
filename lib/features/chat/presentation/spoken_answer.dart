import 'package:flutter/widgets.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/chat.dart';

/// The server's limit for one reading.
const _maxLength = 3000;

/// What "Read aloud" says for an assistant answer.
///
/// With programmes: how many were found, then their names only, so a listener
/// can pick one without sitting through every detail. A question the assistant
/// is asking back is read after the names, or it would be missed. Without
/// programmes: the answer itself.
String spokenAnswer(AppLocalizations l, Locale locale, ChatMessage message) {
  final programmes = message.opportunities;
  final text = programmes.isEmpty
      ? message.plainText
      : [
          l.spokenProgrammeCount('${programmes.length}'),
          for (final (i, p) in programmes.indexed) l.spokenProgramme('${i + 1}', p.title.of(locale)),
          if (message.kind == 'clarification') message.plainText,
        ].join(' ');
  return text.length > _maxLength ? text.substring(0, _maxLength) : text;
}
