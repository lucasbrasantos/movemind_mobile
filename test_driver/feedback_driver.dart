import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final output = Directory('build/feedback-qa');
  await output.create(recursive: true);
  final screenshots = <Map<String, Object>>[];
  await integrationDriver(
    writeResponseOnFailure: true,
    onScreenshot: (name, bytes, [args]) async {
      final filename = '${name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}.png';
      await File('${output.path}/$filename').writeAsBytes(bytes);
      screenshots.add({'filename': filename, 'bytes': bytes.length});
      return true;
    },
    responseDataCallback: (data) async {
      final result = <String, dynamic>{...?data}..remove('screenshots');
      result['screenshots'] = screenshots;
      await File(
        '${output.path}/summary.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(result));
    },
  );
}
