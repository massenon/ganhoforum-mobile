import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ganho_forum/core/network/api_client.dart';
import 'package:ganho_forum/core/storage/key_value_store.dart';
import 'package:ganho_forum/core/storage/session_store.dart';

/// Adaptateur Dio factice : enregistre les requêtes, répond via [handler].
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions o) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(
  int status,
  Object body, {
  Map<String, String> headers = const {},
}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        for (final e in headers.entries) e.key: [e.value],
      },
    );

class Harness {
  Harness(Future<ResponseBody> Function(RequestOptions o) handler,
      {String? token}) {
    adapter = FakeAdapter(handler);
    session = SessionStore(MemoryKeyValueStore());
    if (token != null) session.saveToken(token);
    final dio = Dio()..httpClientAdapter = adapter;
    client = ApiClient(
      session: session,
      dio: dio,
      baseUrl: 'https://example.test/api/mobile/v1',
      onUnauthorized: () async => unauthorized++,
      onDeviceRevoked: () async => revoked++,
    );
  }
  late final FakeAdapter adapter;
  late final SessionStore session;
  late final ApiClient client;
  int unauthorized = 0;
  int revoked = 0;
}
