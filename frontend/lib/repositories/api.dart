import 'dart:convert';

// Set at build time with --dart-define=API_URL=...
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

// The API said no: the HTTP status and the message it sent, as plain text.
class ApiException implements Exception {
  ApiException(this.status, this.message);

  final int status;
  final String message;
}

// "detail" is a string (404, 409) or a list with one item per invalid field
// (422). Pydantic prefixes validator messages with "Value error, ": dropped.
String errorMessage(String body) {
  final detail = jsonDecode(body)['detail'];
  if (detail is String) {
    return detail;
  }
  final first = detail[0];
  final message = '${first['msg']}'.replaceFirst('Value error, ', '');
  return '${first['loc'].last}: $message';
}
