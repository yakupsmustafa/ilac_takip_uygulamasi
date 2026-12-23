import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../data/models/formats.dart';

class OcrResult {
  const OcrResult(this.text, this.expiry);
  final String text;
  final String? expiry;

  factory OcrResult.fromJson(Map<String, dynamic> json) {
    final month = json['son_kullanma_tarihi'] as String?;
    return OcrResult(
      (json['ham_metin'] as String).trim(),
      json['tarih_kaynagi'] == 'anahtar' && Formats.isExpiryMonth(month)
          ? Formats.expiryToDisplay(month!)
          : null,
    );
  }
}

class OcrClient {
  static const base = String.fromEnvironment('OCR_URL');
  static const maxBytes = 5 * 1024 * 1024;

  static Future<Map<String, dynamic>> _request(
    String path, [
    Uint8List? bytes,
  ]) async {
    final client = http.Client();
    try {
      final uri = Uri.parse(base).resolve(path);
      final request = bytes == null
          ? client.get(uri)
          : client.post(
              uri,
              body: bytes,
              headers: {'Content-Type': 'application/octet-stream'},
            );
      final response = await request.timeout(
        Duration(seconds: bytes == null ? 45 : 120),
      );
      if (response.statusCode != 200) {
        throw http.ClientException('OCR HTTP ${response.statusCode}');
      }
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } finally {
      client.close();
    }
  }

  static Future<OcrResult> scan(Uint8List bytes) async =>
      OcrResult.fromJson(await _request('/ocr', bytes));
  static Future<Map<String, dynamic>> catalog() => _request('/catalog');
}
