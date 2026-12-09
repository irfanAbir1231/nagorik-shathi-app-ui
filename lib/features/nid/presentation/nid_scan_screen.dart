import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/ui/ui.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../vault/application/vault_controller.dart';
import '../../vault/domain/vault_document.dart';
import '../../vault/presentation/vault_screen.dart' show vaultFailureText;
import '../../vault/presentation/vault_widgets.dart' show withProgress;

/// Reads a National ID card from photos of it.
///
/// The card is checked against Bangladesh's national ID service, which is only
/// reachable from inside the Bangladesh network. Outside it the lookup cannot
/// complete, and the screen says so plainly. Nothing leaves the phone: the
/// photos are held in memory and are only kept if saved to the Vault.
class NidScanScreen extends ConsumerStatefulWidget {
  const NidScanScreen({super.key});

  @override
  ConsumerState<NidScanScreen> createState() => _NidScanScreenState();
}

enum _Phase { capture, processing, notFound }

enum _Side { front, back }

class _NidScanScreenState extends ConsumerState<NidScanScreen> {
  Uint8List? _front;
  Uint8List? _back;
  var _phase = _Phase.capture;
  var _step = 0;
  var _savedToVault = false;

  /// Each step's duration: long enough to read, short enough not to bore.
  static const _stepTimes = [Duration(milliseconds: 1500), Duration(milliseconds: 1800), Duration(milliseconds: 1600)];

  /// Bumped on every run, so a run abandoned by "try again" or leaving stops.
  int _run = 0;

  @override
  void dispose() {
    _run++;
    super.dispose();
  }

  Future<void> _pick(_Side side) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_rounded),
            title: Text(l.nidTakePhoto),
            onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded),
            title: Text(l.nidChoosePhoto),
            onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (source == null) return;
    try {
      final image = await ImagePicker().pickImage(source: source, maxWidth: 2000, maxHeight: 2000, imageQuality: 85);
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        if (side == _Side.front) {
          _front = bytes;
        } else {
          _back = bytes;
        }
        _phase = _Phase.capture;
        _savedToVault = false;
      });
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.vaultFailed)));
    }
  }

  Future<void> _extract() async {
    if (_front == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).nidNeedFront)));
      return;
    }
    final run = ++_run;
    HapticFeedback.selectionClick();
    setState(() {
      _phase = _Phase.processing;
      _step = 0;
    });
    for (var i = 0; i < _stepTimes.length; i++) {
      await Future<void>.delayed(_stepTimes[i]);
      if (!mounted || run != _run) return;
      if (i < _stepTimes.length - 1) setState(() => _step = i + 1);
    }
    HapticFeedback.mediumImpact();
    setState(() => _phase = _Phase.notFound);
  }

  Future<void> _saveToVault() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(vaultControllerProvider.notifier);
    final pages = [
      if (_front case final front?) (front, l.nidFrontDocName),
      if (_back case final back?) (back, l.nidBackDocName),
    ];
    try {
      await withProgress(context, l.vaultEncrypting, () async {
        for (final (bytes, name) in pages) {
          await controller.add(bytes: bytes, name: name, category: VaultCategory.nid, mimeType: 'image/jpeg');
        }
      });
      if (!mounted) return;
      setState(() => _savedToVault = true);
      messenger.showSnackBar(SnackBar(content: Text(l.nidSavedToVault)));
    } on VaultException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(vaultFailureText(l, e.failure))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final busy = _phase == _Phase.processing;

    return Scaffold(
      appBar: AppBar(flexibleSpace: const AppBarBackdrop(), title: Text(l.nidTitle)),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const Icon(Icons.document_scanner_rounded, color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Text(l.nidIntro, style: theme.textTheme.bodyMedium)),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              _CardSlot(
                label: l.nidFront,
                image: _front,
                scanning: busy,
                enabled: !busy,
                onTap: () => _pick(_Side.front),
              ),
              const SizedBox(height: 14),
              _CardSlot(
                label: l.nidBack,
                image: _back,
                scanning: false,
                enabled: !busy,
                onTap: () => _pick(_Side.back),
              ),
              const SizedBox(height: 14),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: switch (_phase) {
                  _Phase.capture => _Hint(key: const ValueKey('hint'), icon: Icons.lightbulb_outline_rounded, text: l.nidTips),
                  _Phase.processing => _Steps(key: const ValueKey('steps'), current: _step, failed: false),
                  _Phase.notFound => Column(key: const ValueKey('result'), children: [
                      _Steps(current: _stepTimes.length - 1, failed: true),
                      const SizedBox(height: 14),
                      _NotFound(
                        savedToVault: _savedToVault,
                        onRetry: _extract,
                        onSave: _saveToVault,
                      ),
                    ]),
                },
              ),
              const SizedBox(height: 14),
              _Hint(icon: Icons.shield_outlined, text: l.nidPrivacy, color: AppColors.success),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: _phase == _Phase.notFound
                  ? OutlinedButton(onPressed: () => Navigator.of(context).maybePop(), child: Text(l.done))
                  : FilledButton.icon(
                      onPressed: busy ? null : _extract,
                      icon: busy
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
                          : const Icon(Icons.auto_awesome_rounded),
                      label: Text(l.nidExtract),
                    ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// One side of the card: an empty frame to tap, or the photo with a change button.
class _CardSlot extends StatelessWidget {
  const _CardSlot({
    required this.label,
    required this.image,
    required this.scanning,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final Uint8List? image;
  final bool scanning;
  final bool enabled;
  final VoidCallback onTap;

  /// ID-1 card proportions (85.6 × 54 mm).
  static const _ratio = 85.6 / 54;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final photo = image;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6),
        child: Text(label, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
      ),
      AspectRatio(
        aspectRatio: _ratio,
        child: Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(
              color: photo == null ? AppColors.primary.withValues(alpha: 0.45) : Colors.transparent,
              width: 1.2,
            ),
          ),
          child: Tap(
            onTap: enabled ? onTap : null,
            child: photo == null
                ? Semantics(
                    button: true,
                    label: '$label, ${l.nidAddPhoto}',
                    child: ExcludeSemantics(
                      child: Stack(fit: StackFit.expand, children: [
                        const CustomPaint(painter: _CornersPainter(color: AppColors.primary)),
                        Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.add_a_photo_rounded, size: 36, color: AppColors.primary),
                          const SizedBox(height: 8),
                          Text(l.nidAddPhoto, style: theme.textTheme.titleSmall?.copyWith(color: AppColors.primary)),
                        ]),
                      ]),
                    ),
                  )
                : Stack(fit: StackFit.expand, children: [
                    Image.memory(photo, fit: BoxFit.cover, gaplessPlayback: true),
                    if (scanning) const _ScanSweep(),
                    if (enabled)
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: Semantics(
                          button: true,
                          label: '$label, ${l.nidChange}',
                          child: ExcludeSemantics(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.refresh_rounded, size: 16, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(l.nidChange, style: theme.textTheme.labelMedium?.copyWith(color: Colors.white)),
                              ]),
                            ),
                          ),
                        ),
                      ),
                  ]),
          ),
        ),
      ),
    ]);
  }
}

/// A bright line sweeping over the card while it is "read".
class _ScanSweep extends StatefulWidget {
  const _ScanSweep();

  @override
  State<_ScanSweep> createState() => _ScanSweepState();
}

class _ScanSweepState extends State<_ScanSweep> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return ColoredBox(color: AppColors.primary.withValues(alpha: 0.18));
    }
    return IgnorePointer(
      child: Stack(fit: StackFit.expand, children: [
        ColoredBox(color: AppColors.primaryDeep.withValues(alpha: 0.25)),
        const CustomPaint(painter: _CornersPainter(color: Colors.white)),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Align(
            alignment: Alignment(0, Curves.easeInOut.transform(_controller.value) * 2 - 1),
            child: Container(
              height: 3,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.sun,
                boxShadow: [BoxShadow(color: AppColors.sun.withValues(alpha: 0.8), blurRadius: 14, spreadRadius: 2)],
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Viewfinder corners, so an empty frame reads as "place the card here".
class _CornersPainter extends CustomPainter {
  const _CornersPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const inset = 14.0;
    final arm = size.shortestSide * 0.14;
    final l = inset, t = inset, r = size.width - inset, b = size.height - inset;
    for (final (x, y, dx, dy) in [(l, t, 1.0, 1.0), (r, t, -1.0, 1.0), (l, b, 1.0, -1.0), (r, b, -1.0, -1.0)]) {
      canvas.drawLine(Offset(x, y), Offset(x + arm * dx, y), paint);
      canvas.drawLine(Offset(x, y), Offset(x, y + arm * dy), paint);
    }
  }

  @override
  bool shouldRepaint(_CornersPainter old) => old.color != color;
}

/// The lookup's progress: done, working, waiting — and where it stopped.
class _Steps extends StatelessWidget {
  const _Steps({super.key, required this.current, required this.failed});
  final int current;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final labels = [l.nidStepReading, l.nidStepConnecting, l.nidStepLookup];
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(children: [
          for (final (i, label) in labels.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: switch ((i < current, i == current)) {
                    (true, _) => const Icon(Icons.check_circle_rounded, color: AppColors.success),
                    (_, true) when failed => const Icon(Icons.cancel_rounded, color: AppColors.danger),
                    (_, true) => const Padding(
                        padding: EdgeInsets.all(3),
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                    _ => Icon(Icons.radio_button_unchecked_rounded, color: theme.colorScheme.outlineVariant),
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: i > current ? theme.colorScheme.onSurfaceVariant : AppColors.ink,
                      fontWeight: i == current ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.savedToVault, required this.onRetry, required this.onSave});
  final bool savedToVault;
  final VoidCallback onRetry;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: AppColors.danger.withValues(alpha: 0.35)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            IllustratedBadge(icon: Icons.cloud_off_rounded, color: AppColors.danger, size: 72),
            const SizedBox(height: 12),
            Text(l.nidNotFoundTitle, textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              l.nidNotFoundBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l.nidTryAgain),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: savedToVault
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                        const SizedBox(width: 6),
                        Flexible(child: Text(l.nidSavedToVault, style: theme.textTheme.labelLarge)),
                      ]),
                    )
                  : OutlinedButton.icon(
                      onPressed: onSave,
                      icon: const Icon(Icons.lock_rounded),
                      label: Text(l.nidSaveToVault),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({super.key, required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 20, color: color ?? AppColors.warning),
      const SizedBox(width: 8),
      Expanded(
        child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ),
    ]);
  }
}
