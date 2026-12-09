import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdfx/pdfx.dart';

import '../../../core/ui/ui.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../opportunities/presentation/labels.dart' show formatDate;
import '../application/vault_controller.dart';
import '../data/vault_store.dart';
import '../domain/vault_document.dart';
import 'vault_widgets.dart';

/// The document vault: what is kept, who keeps it, and a way to add more.
class VaultScreen extends ConsumerWidget {
  const VaultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(vaultControllerProvider);

    return Scaffold(
      appBar: AppBar(flexibleSpace: const AppBarBackdrop(), title: Text(l.vaultTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => addToVault(context, ref),
        backgroundColor: TechnoNextColors.night,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(l.vaultAdd),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 112), children: [
        const TechnoNextPanel(),
        SectionHeader(
          title: switch (async.value) {
            final docs? when docs.isNotEmpty => '${l.vaultYourDocuments} · ${docs.length}',
            _ => l.vaultYourDocuments,
          },
          icon: Icons.folder_rounded,
          padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
        ),
        ...async.when(
          skipLoadingOnReload: true,
          loading: () => [const Padding(padding: EdgeInsets.all(32), child: Center(child: DotsLoader()))],
          error: (e, _) => [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: ErrorRetry(error: e, onRetry: () => ref.invalidate(vaultControllerProvider)),
            ),
          ],
          data: (docs) => docs.isEmpty
              ? [
                  EmptyState(
                    icon: Icons.inventory_2_rounded,
                    title: l.vaultEmptyTitle,
                    message: l.vaultEmptyBody,
                    actionLabel: l.vaultAdd,
                    onAction: () => addToVault(context, ref),
                  ),
                ]
              : [
                  for (final (i, doc) in docs.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FadeSlideIn(index: i, child: _DocumentTile(doc: doc)),
                    ),
                ],
        ),
        const SizedBox(height: 20),
        const PoweredByTechnoNext(),
      ]),
    );
  }
}

class _DocumentTile extends ConsumerWidget {
  const _DocumentTile({required this.doc});
  final VaultDocument doc;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final color = categoryColor(doc.category);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Tap(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => VaultDocumentScreen(doc: doc)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          child: Row(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(categoryIcon(doc.category), color: color, size: 26),
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(color: TechnoNextColors.night, shape: BoxShape.circle),
                  child: const Icon(Icons.lock_rounded, size: 11, color: TechnoNextColors.amber),
                ),
              ),
            ]),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(doc.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  [
                    categoryLabel(l, doc.category),
                    doc.isPdf ? 'PDF' : formatFileSize(locale, doc.size),
                    formatDate(locale, doc.addedAt),
                  ].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ]),
            ),
            PopupMenuButton<_DocAction>(
              tooltip: MaterialLocalizations.of(context).showMenuTooltip,
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (action) => switch (action) {
                _DocAction.rename => _rename(context, ref),
                _DocAction.delete => _delete(context, ref),
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _DocAction.rename,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.drive_file_rename_outline_rounded),
                    title: Text(l.vaultRename),
                  ),
                ),
                PopupMenuItem(
                  value: _DocAction.delete,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                    title: Text(l.vaultDelete, style: const TextStyle(color: AppColors.danger)),
                  ),
                ),
              ],
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(vaultControllerProvider.notifier);
    final name = await _askForName(context, title: l.vaultRename, initial: doc.name);
    if (name == null || name == doc.name) return;
    if (!await controller.rename(doc, name)) {
      messenger.showSnackBar(SnackBar(content: Text(l.vaultFailed)));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(vaultControllerProvider.notifier);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
        title: Text(l.vaultDeleteTitle),
        content: Text(l.vaultDeleteBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(l.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger, minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.vaultDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final done = await controller.delete(doc);
    messenger.showSnackBar(SnackBar(content: Text(done ? l.vaultDeleted : l.vaultFailed)));
  }
}

enum _DocAction { rename, delete }

/* ------------------------------------------------------------------ adding */

enum _Source { camera, gallery, files }

/// Asks where the document comes from, what to call it, then encrypts and keeps it.
Future<void> addToVault(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final source = await showModalBottomSheet<_Source>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(l.vaultAdd, style: Theme.of(ctx).textTheme.titleLarge),
        ),
        ListTile(
          leading: const Icon(Icons.photo_camera_rounded),
          title: Text(l.vaultFromCamera),
          onTap: () => Navigator.of(ctx).pop(_Source.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library_rounded),
          title: Text(l.vaultFromGallery),
          onTap: () => Navigator.of(ctx).pop(_Source.gallery),
        ),
        ListTile(
          leading: const Icon(Icons.picture_as_pdf_rounded),
          title: Text(l.vaultFromFiles),
          onTap: () => Navigator.of(ctx).pop(_Source.files),
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (source == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final _Picked? picked;
  try {
    picked = await _pick(source);
  } on VaultException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(vaultFailureText(l, e.failure))));
    return;
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l.vaultFailed)));
    return;
  }
  if (picked == null || !context.mounted) return;

  final details = await _askForDetails(context, initialName: picked.suggestedName);
  if (details == null || !context.mounted) return;

  await saveToVault(
    context,
    ref,
    bytes: picked.bytes,
    name: details.name,
    category: details.category,
    mimeType: picked.mimeType,
    successMessage: l.vaultSaved,
  );
}

/// Encrypts and keeps one document, with progress and a result message.
Future<bool> saveToVault(
  BuildContext context,
  WidgetRef ref, {
  required Uint8List bytes,
  required String name,
  required VaultCategory category,
  required String mimeType,
  required String successMessage,
}) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final controller = ref.read(vaultControllerProvider.notifier);
  try {
    await withProgress(
      context,
      l.vaultEncrypting,
      () => controller.add(bytes: bytes, name: name, category: category, mimeType: mimeType),
    );
    HapticFeedback.lightImpact();
    messenger.showSnackBar(SnackBar(content: Text(successMessage)));
    return true;
  } on VaultException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(vaultFailureText(l, e.failure))));
    return false;
  }
}

String vaultFailureText(AppLocalizations l, VaultFailure failure) => switch (failure) {
      VaultFailure.tooLarge => l.vaultTooLarge('${VaultStore.maxBytes ~/ (1024 * 1024)}'),
      VaultFailure.unsupported => l.vaultUnsupported,
      VaultFailure.failed => l.vaultFailed,
    };

class _Picked {
  const _Picked(this.bytes, this.mimeType, this.suggestedName);
  final Uint8List bytes;
  final String mimeType;
  final String suggestedName;
}

Future<_Picked?> _pick(_Source source) async {
  switch (source) {
    case _Source.camera:
    case _Source.gallery:
      final image = await ImagePicker().pickImage(
        source: source == _Source.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 85,
      );
      if (image == null) return null;
      final mime = vaultMimeType(image.name) ?? 'image/jpeg';
      final bytes = await image.readAsBytes();
      if (bytes.length > VaultStore.maxBytes) throw const VaultException(VaultFailure.tooLarge);
      return _Picked(bytes, mime, source == _Source.camera ? '' : _baseName(image.name));
    case _Source.files:
      final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['pdf']);
      final file = files.firstOrNull;
      if (file == null) return null;
      final mime = vaultMimeType(file.name);
      if (mime == null) throw const VaultException(VaultFailure.unsupported);
      final length = await file.length();
      if (length != null && length > VaultStore.maxBytes) throw const VaultException(VaultFailure.tooLarge);
      final bytes = await file.readAsBytes();
      if (bytes.length > VaultStore.maxBytes) throw const VaultException(VaultFailure.tooLarge);
      return _Picked(bytes, mime, _baseName(file.name));
  }
}

String _baseName(String fileName) {
  final dot = fileName.lastIndexOf('.');
  return (dot > 0 ? fileName.substring(0, dot) : fileName).replaceAll('_', ' ').trim();
}

Future<String?> _askForName(BuildContext context, {required String title, required String initial}) {
  final l = AppLocalizations.of(context);
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 80,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l.vaultNameLabel),
        onSubmitted: (v) {
          if (v.trim().isNotEmpty) Navigator.of(ctx).pop(v.trim());
        },
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () {
            final v = controller.text.trim();
            if (v.isNotEmpty) Navigator.of(ctx).pop(v);
          },
          child: Text(l.vaultSave),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}

Future<({String name, VaultCategory category})?> _askForDetails(BuildContext context, {required String initialName}) {
  final l = AppLocalizations.of(context);
  final nameController = TextEditingController(text: initialName);
  var category = VaultCategory.other;
  var showError = false;
  return showDialog<({String name, VaultCategory category})>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        void submit() {
          final name = nameController.text.trim();
          if (name.isEmpty) {
            setState(() => showError = true);
            return;
          }
          Navigator.of(ctx).pop((name: name, category: category));
        }

        return AlertDialog(
          scrollable: true,
          title: Text(l.vaultAdd),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
              controller: nameController,
              autofocus: initialName.isEmpty,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l.vaultNameLabel,
                errorText: showError ? l.errRequired : null,
              ),
              onChanged: (_) {
                if (showError) setState(() => showError = false);
              },
              onSubmitted: (_) => submit(),
            ),
            const SizedBox(height: 8),
            Text(l.vaultCategoryLabel, style: Theme.of(ctx).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in VaultCategory.values)
                ChoiceChip(
                  avatar: Icon(categoryIcon(c), size: 18, color: categoryColor(c)),
                  label: Text(categoryLabel(l, c)),
                  selected: category == c,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => category = c),
                ),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l.cancel)),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: submit,
              icon: const Icon(Icons.lock_rounded, size: 18),
              label: Text(l.vaultSave),
            ),
          ],
        );
      },
    ),
  ).whenComplete(nameController.dispose);
}

/* ----------------------------------------------------------------- viewing */

/// Decrypts one document and shows it: photos zoomable, PDFs page by page.
class VaultDocumentScreen extends ConsumerStatefulWidget {
  const VaultDocumentScreen({super.key, required this.doc});
  final VaultDocument doc;

  @override
  ConsumerState<VaultDocumentScreen> createState() => _VaultDocumentScreenState();
}

class _VaultDocumentScreenState extends ConsumerState<VaultDocumentScreen> {
  late final Future<Uint8List> _bytes = ref.read(vaultControllerProvider.notifier).read(widget.doc);
  PdfControllerPinch? _pdf;

  @override
  void dispose() {
    _pdf?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: TechnoNextColors.night,
      appBar: AppBar(
        backgroundColor: TechnoNextColors.night,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text(widget.doc.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 14), child: TechnoNextLogo(size: 28)),
        ],
      ),
      body: FutureBuilder<Uint8List>(
        future: _bytes,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _Failed(message: l.vaultOpenFailed);
          final bytes = snapshot.data;
          if (bytes == null) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const DotsLoader(color: TechnoNextColors.amber),
                const SizedBox(height: 14),
                Text(l.vaultOpening, style: const TextStyle(color: Colors.white70)),
              ]),
            );
          }
          if (widget.doc.isPdf) {
            final pdf = _pdf ??= PdfControllerPinch(document: PdfDocument.openData(bytes));
            return PdfViewPinch(
              controller: pdf,
              backgroundDecoration: const BoxDecoration(color: TechnoNextColors.night),
              builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
                options: const DefaultBuilderOptions(),
                documentLoaderBuilder: (_) => const Center(child: DotsLoader(color: TechnoNextColors.amber)),
                pageLoaderBuilder: (_) => const Center(child: DotsLoader(color: TechnoNextColors.amber)),
                errorBuilder: (_, _) => _Failed(message: l.vaultOpenFailed),
              ),
            );
          }
          return InteractiveViewer(
            minScale: 1,
            maxScale: 6,
            child: Center(
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => _Failed(message: l.vaultOpenFailed),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.broken_image_rounded, color: Colors.white54, size: 56),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
          ]),
        ),
      );
}
