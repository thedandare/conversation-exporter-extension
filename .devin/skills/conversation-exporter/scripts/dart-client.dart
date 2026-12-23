// Conversation Exporter — Dart client examples.
// Requires: dart:io only. Run: dart run dart-client.dart
// Env: CONVERSATION_EXPORTER_URL (default http://127.0.0.1:8765),
//      CONVERSATION_EXPORTER_TOKEN (sent as X-Token header when set)
import 'dart:convert';
import 'dart:io';

final _base =
    Platform.environment['CONVERSATION_EXPORTER_URL'] ??
    'http://127.0.0.1:8765';
final _token = Platform.environment['CONVERSATION_EXPORTER_TOKEN'];

Future<Map<String, dynamic>> _post(
  String path,
  Map<String, dynamic> body,
) async {
  final client = HttpClient();
  final req = await client.postUrl(Uri.parse('$_base$path'));
  req.headers.contentType = ContentType.json;
  if (_token != null) req.headers.set('X-Token', _token!);
  req.write(jsonEncode(body));
  final resp = await req.close();
  final text = await utf8.decoder.bind(resp).join();
  client.close();
  return jsonDecode(text) as Map<String, dynamic>;
}

Future<void> enviarNoChat(String texto, {int? tabId, String? urlContains}) async {
  final body = <String, dynamic>{'texto': texto}
    ..addAll({
      if (tabId != null) 'tabId': tabId,
      if (urlContains != null) 'urlContains': urlContains,
    });
  print(await _post('/enviar-no-chat', body));
  // {"ok":true,"via":"botão de enviar","tabId":123,...}
}

Future<void> atualizarExportacao({
  String formato = 'md',
  String? nomeDoChat,
  String? urlContains,
  bool rolar = true,
}) async {
  print(await _post('/atualizar-exportacao', {
    'formato': formato,
    if (nomeDoChat != null) 'nomeDoChat': nomeDoChat,
    if (urlContains != null) 'urlContains': urlContains,
    'rolar': rolar,
  }));
  // {"ok":true,"arquivo":"/home/voce/chat_Muse","mensagens":42,...}
}

Future<void> status() async {
  final client = HttpClient();
  final req = await client.postUrl(Uri.parse('$_base/comando'));
  req.headers.contentType = ContentType.json;
  if (_token != null) req.headers.set('X-Token', _token!);
  req.write(jsonEncode({'tipo': 'status'}));
  final resp = await req.close();
  print(await utf8.decoder.bind(resp).join());
  client.close();
}

Future<void> main() async {
  await enviarNoChat('Hello from Dart!');
  await atualizarExportacao(formato: 'md');
  await status();
}
