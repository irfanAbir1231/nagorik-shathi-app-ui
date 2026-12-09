/// What kind of paper a vault document is; decides its icon and colour.
enum VaultCategory {
  nid('nid'),
  birth('birth'),
  education('education'),
  medical('medical'),
  land('land'),
  other('other');

  const VaultCategory(this.wire);
  final String wire;

  static VaultCategory parse(Object? value) =>
      VaultCategory.values.where((c) => c.wire == value).firstOrNull ?? VaultCategory.other;
}

/// One document kept in the vault. Only this description is listed; the file
/// itself stays encrypted until it is opened.
class VaultDocument {
  const VaultDocument({
    required this.id,
    required this.name,
    required this.category,
    required this.mimeType,
    required this.size,
    required this.addedAt,
  });

  final String id;
  final String name;
  final VaultCategory category;
  final String mimeType;

  /// Size of the original file, in bytes.
  final int size;
  final DateTime addedAt;

  bool get isPdf => mimeType == 'application/pdf';
  bool get isImage => mimeType.startsWith('image/');

  VaultDocument copyWith({String? name, VaultCategory? category}) => VaultDocument(
        id: id,
        name: name ?? this.name,
        category: category ?? this.category,
        mimeType: mimeType,
        size: size,
        addedAt: addedAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'category': category.wire,
        'mimeType': mimeType,
        'size': size,
        'addedAt': addedAt.toUtc().toIso8601String(),
      };

  factory VaultDocument.fromJson(Map<String, dynamic> json) => VaultDocument(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        category: VaultCategory.parse(json['category']),
        mimeType: json['mimeType'] as String? ?? 'application/octet-stream',
        size: (json['size'] as num?)?.toInt() ?? 0,
        addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Why a document could not be added.
enum VaultFailure { tooLarge, unsupported, failed }

class VaultException implements Exception {
  const VaultException(this.failure);
  final VaultFailure failure;
}
