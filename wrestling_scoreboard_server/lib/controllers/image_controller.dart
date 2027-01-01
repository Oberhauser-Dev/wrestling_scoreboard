import 'dart:convert';
import 'dart:typed_data';

import 'package:logging/logging.dart';
import 'package:mime/mime.dart';
import 'package:postgres/postgres.dart' as psql;
import 'package:shelf/shelf.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

final _logger = Logger('ImageController');

/// The supported formats of uploaded images.
enum ImageFormat {
  jpeg('image/jpeg', 'jpg'),
  png('image/png', 'png'),
  webp('image/webp', 'webp'),
  svg('image/svg+xml', 'svg');

  final String mimeType;
  final String fileExtension;

  const ImageFormat(this.mimeType, this.fileExtension);

  static ImageFormat fromMimeType(String mimeType) => values.singleWhere((format) => format.mimeType == mimeType);

  /// Detects the format by the content, as neither the file name nor the content type of a request are reliable.
  static ImageFormat? detect(Uint8List data) {
    // The path is omitted, as it would be the fallback for unknown contents.
    final mimeType = lookupMimeType('', headerBytes: data);
    if (mimeType != null) return values.where((format) => format.mimeType == mimeType).firstOrNull;
    try {
      // SVGs are text without a magic number. The root element can be preceded by a declaration, a doctype and comments.
      final isSvg = RegExp(
        r'^\uFEFF?\s*(<\?.*?\?>\s*|<!--.*?-->\s*|<!DOCTYPE[^>\[]*(\[.*?\]\s*)?>\s*)*<svg[\s>]',
        dotAll: true,
        caseSensitive: false,
      ).hasMatch(utf8.decode(data));
      return isSvg ? svg : null;
    } on FormatException {
      return null;
    }
  }
}

/// Stores uploaded images, which are then used by the `imageUri` of entities.
///
/// Images don't belong to an entity, so they have no scope. Whoever may modify any entity can upload them, whereas the
/// access to an entity is checked on setting its `imageUri`.
class ImageController {
  static const tableName = 'image';

  /// The maximum size of an image in bytes.
  static const maxSize = 1024 * 1024;

  /// The time to use an image after its upload, until it is deleted.
  static const unusedLifetime = Duration(hours: 24);

  /// The tables of all entities implementing [ImageObjectData].
  static const _referencingTables = [Organization.cTableName, Club.cTableName, Person.cTableName];

  /// The path relative to the API, which is the value of the `imageUri`.
  static String _getPath(String hash, ImageFormat format) => '/$tableName/$hash.${format.fileExtension}';

  /// Stores the image of the body. Returns its path relative to the API.
  Future<Response> postRequestUpload(Request request, AccessControl access) async {
    await access.checkAnyWrite();

    final builder = BytesBuilder(copy: false);
    await for (final chunk in request.read()) {
      builder.add(chunk);
      if (builder.length > maxSize) return Response(413, body: 'The image must not exceed $maxSize bytes');
    }
    final data = builder.takeBytes();
    final format = ImageFormat.detect(data);
    if (format == null) {
      throw InvalidParameterException(
        'The image must have one of the formats: ${ImageFormat.values.map((format) => format.name).join(', ')}',
      );
    }

    var fileName = request.url.queryParameters['file_name'];
    if (fileName != null && fileName.length > 255) fileName = fileName.substring(0, 255);

    final connection = PostgresDb().connection;
    final hash = await connection.runTx((tx) async {
      final hashResult = await tx.execute(
        psql.Sql.named("SELECT encode(sha256(@data:bytea), 'hex')"),
        parameters: {'data': data},
      );
      final hash = hashResult.single.single as String;
      // An unused image could be deleted, before the entity is saved. So treat it as a new one.
      await tx.execute(
        psql.Sql.named('DELETE FROM $tableName WHERE hash = @hash AND $_isUnused'),
        parameters: {'hash': hash},
      );
      await tx.execute(
        psql.Sql.named('''
          INSERT INTO $tableName (hash, mime_type, data, file_name, created_by)
          VALUES (@hash, @mimeType, @data:bytea, @fileName, @createdBy:int4)
          ON CONFLICT (hash) DO NOTHING
          '''),
        parameters: {
          'hash': hash,
          'mimeType': format.mimeType,
          'data': data,
          'fileName': fileName,
          'createdBy': access.user?.id,
        },
      );
      return hash;
    });
    return Response.ok(jsonEncode(_getPath(hash, format)));
  }

  /// The content of an image. It can be loaded without signing in, but only by its path, which cannot be guessed.
  /// The path itself is hidden, if the entity is obfuscated.
  Future<Response> getRequestImage(Request request, String fileName) async {
    final result = await PostgresDb().connection.execute(
      psql.Sql.named('SELECT mime_type, data FROM $tableName WHERE hash = @hash'),
      parameters: {'hash': fileName.split('.').first},
    );
    final row = result.firstOrNull?.toColumnMap();
    if (row == null || !fileName.endsWith('.${ImageFormat.fromMimeType(row['mime_type']).fileExtension}')) {
      throw NotFoundException('Image $fileName not found');
    }
    return Response.ok(
      row['data'] as Uint8List,
      headers: {
        'content-type': row['mime_type'] as String,
        // The path changes with the content.
        'cache-control': 'public, max-age=31536000, immutable',
        // Avoid executing scripts, if opening an SVG directly in the browser.
        'content-security-policy': "default-src 'none'; style-src 'unsafe-inline'; sandbox",
        'x-content-type-options': 'nosniff',
      },
    );
  }

  /// The metadata of all images.
  Future<Response> getRequestMany(Request request, AccessControl access) async {
    await access.checkGlobal(UserPrivilege.admin);
    final result = await PostgresDb().connection.execute('''
      SELECT hash, mime_type, file_name, length(data) AS size, created_by, created_at
      FROM $tableName ORDER BY created_at DESC
      ''');
    return Response.ok(
      jsonEncode(
        result.map((row) => row.toColumnMap()).map((image) {
          return {
            'path': _getPath(image['hash'], ImageFormat.fromMimeType(image['mime_type'])),
            'mimeType': image['mime_type'],
            'fileName': image['file_name'],
            'size': image['size'],
            'createdBy': image['created_by'],
            'createdAt': (image['created_at'] as DateTime).toIso8601String(),
          };
        }).toList(),
      ),
    );
  }

  /// Whether an image is not referenced by any entity. The hash is sufficient to identify it.
  static final _isUnused = _referencingTables
      .map(
        (table) =>
            "NOT EXISTS (SELECT 1 FROM $table WHERE $table.image_uri LIKE '/$tableName/' || $tableName.hash || '.%')",
      )
      .join(' AND ');

  /// Deletes the images, which are not used anymore. Returns the number of them.
  Future<int> deleteUnused() async {
    final result = await PostgresDb().connection.execute(
      psql.Sql.named(
        "DELETE FROM $tableName WHERE created_at <= now() - @seconds:int4 * interval '1 second' AND $_isUnused",
      ),
      parameters: {'seconds': unusedLifetime.inSeconds},
    );
    final count = result.affectedRows;
    if (count > 0) _logger.info('Deleted $count unused images');
    return count;
  }
}
