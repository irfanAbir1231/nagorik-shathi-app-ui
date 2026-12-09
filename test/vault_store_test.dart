import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shebar_janala_app/features/vault/application/vault_controller.dart';
import 'package:shebar_janala_app/features/vault/data/vault_store.dart';
import 'package:shebar_janala_app/features/vault/domain/vault_document.dart';

void main() {
  late Directory root;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    root = await Directory.systemTemp.createTemp('vault_test');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  VaultStore storeFor(String userId) => VaultStore(userId, baseDir: () async => root);

  final bytes = Uint8List.fromList(List.generate(5000, (i) => i % 251));

  test('a document comes back exactly as it went in, and is not stored in the clear', () async {
    final store = storeFor('user-1');
    final doc = await store.add(bytes: bytes, name: ' Birth certificate ', category: VaultCategory.birth, mimeType: 'image/jpeg');

    expect(doc.name, 'Birth certificate');
    expect(await store.read(doc), bytes);

    final onDisk = await File('${root.path}/vault/user-1/${doc.id}.bin').readAsBytes();
    expect(onDisk, isNot(bytes));
    expect(onDisk.length, bytes.length + 12 + 16); // nonce + tag
  });

  test('the list survives a new store (an app restart), newest first', () async {
    final first = storeFor('user-1');
    await first.add(bytes: bytes, name: 'A', category: VaultCategory.nid, mimeType: 'image/png');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await first.add(bytes: bytes, name: 'B', category: VaultCategory.other, mimeType: 'application/pdf');

    final docs = await storeFor('user-1').list();
    expect(docs.map((d) => d.name), ['B', 'A']);
    expect(docs.first.isPdf, isTrue);
  });

  test('rename and delete', () async {
    final store = storeFor('user-1');
    final doc = await store.add(bytes: bytes, name: 'Old', category: VaultCategory.land, mimeType: 'image/jpeg');

    expect((await store.rename(doc, 'New')).single.name, 'New');
    expect(await store.delete(doc), isEmpty);
    expect(await File('${root.path}/vault/user-1/${doc.id}.bin').exists(), isFalse);
  });

  test('each account sees only its own documents', () async {
    await storeFor('user-1').add(bytes: bytes, name: 'Mine', category: VaultCategory.nid, mimeType: 'image/jpeg');
    expect(await storeFor('user-2').list(), isEmpty);
  });

  test('a file over the limit is refused', () async {
    final big = Uint8List(VaultStore.maxBytes + 1);
    await expectLater(
      storeFor('user-1').add(bytes: big, name: 'Big', category: VaultCategory.other, mimeType: 'application/pdf'),
      throwsA(isA<VaultException>().having((e) => e.failure, 'failure', VaultFailure.tooLarge)),
    );
  });

  test('destroy removes the files and the key', () async {
    final store = storeFor('user-1');
    await store.add(bytes: bytes, name: 'X', category: VaultCategory.other, mimeType: 'image/jpeg');
    await store.destroy();
    expect(await Directory('${root.path}/vault/user-1').exists(), isFalse);
    expect(await storeFor('user-1').list(), isEmpty);
  });

  test('only photos and PDFs are accepted by type', () {
    expect(vaultMimeType('scan.PDF'), 'application/pdf');
    expect(vaultMimeType('photo.jpeg'), 'image/jpeg');
    expect(vaultMimeType('notes.docx'), isNull);
    expect(vaultMimeType('noextension'), isNull);
  });
}
