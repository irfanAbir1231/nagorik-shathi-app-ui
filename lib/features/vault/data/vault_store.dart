import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/vault_document.dart';

/// The signed-in person's document vault.
///
/// Every file, and the list that names them, is encrypted with AES-256-GCM
/// before it touches storage. The key is random, one per account, and lives in
/// the platform keystore (Android Keystore / iOS Keychain), never next to the
/// files. Encryption runs on a background isolate so the screen stays smooth.
///
/// Files sit in the app's private storage, under a folder per account, so a
/// second person signing in on the same phone sees only their own vault.
class VaultStore {
  VaultStore(this.userId, {FlutterSecureStorage? keystore, Future<Directory> Function()? baseDir})
      : _keystore = keystore ?? const FlutterSecureStorage(),
        _baseDir = baseDir ?? getApplicationSupportDirectory;

  final String userId;
  final FlutterSecureStorage _keystore;
  final Future<Directory> Function() _baseDir;

  /// Larger files are refused: they would be slow to encrypt on a modest phone.
  static const maxBytes = 15 * 1024 * 1024;

  static const _index = 'index.bin';
  static const _nonceLength = 12;
  static const _macLength = 16;

  String get _account => userId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  String get _keyName => 'vault_key_$_account';

  Directory? _dir;
  List<int>? _key;

  Future<Directory> _folder() async {
    if (_dir case final dir?) return dir;
    final dir = Directory('${(await _baseDir()).path}/vault/$_account');
    if (!await dir.exists()) await dir.create(recursive: true);
    return _dir = dir;
  }

  Future<List<int>> _secret() async {
    if (_key case final key?) return key;
    final stored = await _keystore.read(key: _keyName);
    if (stored != null) return _key = base64Decode(stored);
    final random = Random.secure();
    final key = List<int>.generate(32, (_) => random.nextInt(256));
    await _keystore.write(key: _keyName, value: base64Encode(key));
    return _key = key;
  }

  /* ------------------------------------------------------------- documents */

  Future<List<VaultDocument>> list() async {
    final file = File('${(await _folder()).path}/$_index');
    if (!await file.exists()) return const [];
    final plain = await _decrypt(await file.readAsBytes());
    final raw = jsonDecode(utf8.decode(plain)) as List;
    final docs = [for (final d in raw) VaultDocument.fromJson(d as Map<String, dynamic>)];
    docs.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return docs;
  }

  /// Encrypts [bytes] and records them; returns the new document.
  Future<VaultDocument> add({
    required Uint8List bytes,
    required String name,
    required VaultCategory category,
    required String mimeType,
  }) async {
    if (bytes.length > maxBytes) throw const VaultException(VaultFailure.tooLarge);
    final doc = VaultDocument(
      id: _newId(),
      name: name.trim(),
      category: category,
      mimeType: mimeType,
      size: bytes.length,
      addedAt: DateTime.now(),
    );
    final folder = await _folder();
    await File('${folder.path}/${doc.id}.bin').writeAsBytes(await _encrypt(bytes), flush: true);
    try {
      await _writeIndex([doc, ...await list()]);
    } catch (_) {
      await _deleteQuietly(File('${folder.path}/${doc.id}.bin'));
      rethrow;
    }
    return doc;
  }

  /// The original file, decrypted.
  Future<Uint8List> read(VaultDocument doc) async {
    final file = File('${(await _folder()).path}/${doc.id}.bin');
    return _decrypt(await file.readAsBytes());
  }

  Future<List<VaultDocument>> rename(VaultDocument doc, String name) async {
    final docs = [for (final d in await list()) d.id == doc.id ? d.copyWith(name: name.trim()) : d];
    await _writeIndex(docs);
    return docs;
  }

  Future<List<VaultDocument>> delete(VaultDocument doc) async {
    final docs = [for (final d in await list()) if (d.id != doc.id) d];
    await _writeIndex(docs);
    await _deleteQuietly(File('${(await _folder()).path}/${doc.id}.bin'));
    return docs;
  }

  /// Removes the whole vault and its key: used when the account is deleted.
  Future<void> destroy() async {
    final dir = await _folder();
    if (await dir.exists()) await dir.delete(recursive: true);
    await _keystore.delete(key: _keyName);
    _dir = null;
    _key = null;
  }

  /* ----------------------------------------------------------- internals */

  Future<void> _writeIndex(List<VaultDocument> docs) async {
    final plain = utf8.encode(jsonEncode([for (final d in docs) d.toJson()]));
    final target = File('${(await _folder()).path}/$_index');
    // Written beside it first, then swapped in: a crash mid-write never leaves
    // a half-written list that would hide every document.
    final temp = File('${target.path}.tmp');
    await temp.writeAsBytes(await _encrypt(Uint8List.fromList(plain)), flush: true);
    await temp.rename(target.path);
  }

  Future<Uint8List> _encrypt(Uint8List plain) async => _sealOffThread(await _secret(), plain);

  Future<Uint8List> _decrypt(Uint8List sealed) async => _openOffThread(await _secret(), sealed);

  // Static, so the isolate receives only the key and the bytes, never the store.
  static Future<Uint8List> _sealOffThread(List<int> key, Uint8List plain) => Isolate.run(() async {
        final box = await AesGcm.with256bits().encrypt(plain, secretKey: SecretKey(key));
        return Uint8List.fromList(box.concatenation());
      });

  static Future<Uint8List> _openOffThread(List<int> key, Uint8List sealed) => Isolate.run(() async {
        final box = SecretBox.fromConcatenation(sealed, nonceLength: _nonceLength, macLength: _macLength);
        return Uint8List.fromList(await AesGcm.with256bits().decrypt(box, secretKey: SecretKey(key)));
      });

  static String _newId() {
    final random = Random.secure();
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final tail = List.generate(8, (_) => random.nextInt(36).toRadixString(36)).join();
    return '$stamp$tail';
  }

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
