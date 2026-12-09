import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../data/vault_store.dart';
import '../domain/vault_document.dart';

/// The signed-in person's vault, or null when nobody is signed in. A new store
/// is made when the account changes, so no one ever sees another's documents.
final vaultStoreProvider = Provider<VaultStore?>((ref) {
  final userId = ref.watch(authControllerProvider.select((a) => a.value?.id));
  return userId == null ? null : VaultStore(userId);
});

class VaultController extends AsyncNotifier<List<VaultDocument>> {
  VaultStore? get _store => ref.read(vaultStoreProvider);

  @override
  Future<List<VaultDocument>> build() async {
    final store = ref.watch(vaultStoreProvider);
    return store == null ? const [] : store.list();
  }

  /// Encrypts and keeps a document. Throws [VaultException] when it cannot.
  Future<VaultDocument> add({
    required Uint8List bytes,
    required String name,
    required VaultCategory category,
    required String mimeType,
  }) async {
    final store = _store;
    if (store == null) throw const VaultException(VaultFailure.failed);
    if (!_supported(mimeType)) throw const VaultException(VaultFailure.unsupported);
    final VaultDocument doc;
    try {
      doc = await store.add(bytes: bytes, name: name, category: category, mimeType: mimeType);
    } on VaultException {
      rethrow;
    } catch (_) {
      throw const VaultException(VaultFailure.failed);
    }
    state = AsyncData([doc, ...?state.value]);
    return doc;
  }

  Future<bool> rename(VaultDocument doc, String name) => _apply((s) => s.rename(doc, name));

  Future<bool> delete(VaultDocument doc) => _apply((s) => s.delete(doc));

  Future<Uint8List> read(VaultDocument doc) {
    final store = _store;
    if (store == null) throw const VaultException(VaultFailure.failed);
    return store.read(doc);
  }

  Future<bool> _apply(Future<List<VaultDocument>> Function(VaultStore store) change) async {
    final store = _store;
    if (store == null) return false;
    try {
      state = AsyncData(await change(store));
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool _supported(String mimeType) => mimeType == 'application/pdf' || mimeType.startsWith('image/');
}

final vaultControllerProvider =
    AsyncNotifierProvider<VaultController, List<VaultDocument>>(VaultController.new);

/// The MIME type for a picked file's name, or null when the vault cannot keep it.
String? vaultMimeType(String fileName) {
  final dot = fileName.lastIndexOf('.');
  final ext = dot == -1 ? '' : fileName.substring(dot + 1).toLowerCase();
  return switch (ext) {
    'pdf' => 'application/pdf',
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => null,
  };
}
