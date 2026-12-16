import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

/// Converts a picked image into a Dio [MultipartFile] using in-memory bytes
/// (works uniformly on web and mobile, unlike `MultipartFile.fromFile`).
Future<MultipartFile> xFileToMultipart(XFile file) async {
  final bytes = await file.readAsBytes();
  final name = file.name.contains('.') ? file.name : '${file.name}.jpg';
  final ext = name.split('.').last.toLowerCase();
  final subtype = switch (ext) {
    'png' => 'png',
    'webp' => 'webp',
    'gif' => 'gif',
    'heic' => 'heic',
    'heif' => 'heif',
    _ => 'jpeg',
  };
  return MultipartFile.fromBytes(
    bytes,
    filename: name,
    contentType: DioMediaType('image', subtype),
  );
}
