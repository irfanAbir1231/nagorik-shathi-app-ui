import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/ui/ui.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/vault_document.dart';

/// TechnoNext's brand colours, taken from its mark: amber into crimson on near-black.
abstract final class TechnoNextColors {
  static const night = Color(0xFF161616);
  static const nightRaised = Color(0xFF242424);
  static const amber = Color(0xFFFF9F0A);
  static const crimson = Color(0xFFFF1F5A);
  static const gradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [amber, crimson],
  );
}

const _logoAsset = 'assets/brand/technonext_logo.png';

class TechnoNextLogo extends StatelessWidget {
  const TechnoNextLogo({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset(
          _logoAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          semanticLabel: 'TechnoNext',
          filterQuality: FilterQuality.medium,
        ),
      );
}

/// The vault's masthead: who provides the storage, and how it is protected.
class TechnoNextPanel extends StatelessWidget {
  const TechnoNextPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [TechnoNextColors.night, TechnoNextColors.nightRaised],
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Semantics(
          container: true,
          label: '${l.vaultPoweredBy} ${l.vaultCompany}',
          child: ExcludeSemantics(
            child: Row(children: [
              const TechnoNextLogo(size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    l.vaultPoweredBy,
                    style: theme.textTheme.labelLarge?.copyWith(color: Colors.white.withValues(alpha: 0.7)),
                  ),
                  Text(
                    l.vaultCompany,
                    style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Container(height: 1, color: Colors.white.withValues(alpha: 0.1)),
        const SizedBox(height: 16),
        Row(children: [
          ShaderMask(
            shaderCallback: TechnoNextColors.gradient.createShader,
            child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l.vaultSecureTitle,
              style: theme.textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Text(
          l.vaultSecureBody,
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.78)),
        ),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _Badge(icon: Icons.lock_rounded, label: l.vaultBadgeEncrypted),
          _Badge(icon: Icons.person_rounded, label: l.vaultBadgePrivate),
        ]),
      ]),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: TechnoNextColors.amber.withValues(alpha: 0.6)),
          color: TechnoNextColors.amber.withValues(alpha: 0.12),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: TechnoNextColors.amber),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white),
          ),
        ]),
      );
}

/// A one-line "Powered by TechnoNext Limited" sign-off.
class PoweredByTechnoNext extends StatelessWidget {
  const PoweredByTechnoNext({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Semantics(
      label: '${l.vaultPoweredBy} ${l.vaultCompany}',
      child: ExcludeSemantics(
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(l.vaultPoweredBy, style: muted),
          const SizedBox(width: 6),
          const TechnoNextLogo(size: 20),
          const SizedBox(width: 6),
          Text(l.vaultCompany, style: muted?.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink)),
        ]),
      ),
    );
  }
}

String categoryLabel(AppLocalizations l, VaultCategory c) => switch (c) {
      VaultCategory.nid => l.vaultCatNid,
      VaultCategory.birth => l.vaultCatBirth,
      VaultCategory.education => l.vaultCatEducation,
      VaultCategory.medical => l.vaultCatMedical,
      VaultCategory.land => l.vaultCatLand,
      VaultCategory.other => l.vaultCatOther,
    };

IconData categoryIcon(VaultCategory c) => switch (c) {
      VaultCategory.nid => Icons.badge_rounded,
      VaultCategory.birth => Icons.child_care_rounded,
      VaultCategory.education => Icons.school_rounded,
      VaultCategory.medical => Icons.medical_services_rounded,
      VaultCategory.land => Icons.landscape_rounded,
      VaultCategory.other => Icons.description_rounded,
    };

Color categoryColor(VaultCategory c) => switch (c) {
      VaultCategory.nid => AppColors.primary,
      VaultCategory.birth => const Color(0xFF6B4FBB),
      VaultCategory.education => const Color(0xFF00838F),
      VaultCategory.medical => AppColors.danger,
      VaultCategory.land => AppColors.success,
      VaultCategory.other => AppColors.warning,
    };

/// "1.4 MB", "320 KB", in the reader's digits.
String formatFileSize(Locale locale, int bytes) {
  final lang = locale.languageCode;
  if (bytes >= 1024 * 1024) return '${NumberFormat('0.0', lang).format(bytes / (1024 * 1024))} MB';
  return '${NumberFormat.decimalPattern(lang).format((bytes / 1024).ceil())} KB';
}

/// Shows a blocking progress dialog while [work] runs, and returns its result.
Future<T> withProgress<T>(BuildContext context, String message, Future<T> Function() work) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(children: [
          const DotsLoader(),
          const SizedBox(width: 18),
          Expanded(child: Text(message, style: Theme.of(ctx).textTheme.bodyLarge)),
        ]),
      ),
    ),
  );
  try {
    return await work();
  } finally {
    navigator.pop();
  }
}
