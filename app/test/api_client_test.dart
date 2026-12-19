import 'dart:typed_data';

import 'package:app/data/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adds the persisted device ID to every request', () async {
    final adapter = _CapturingAdapter();
    final dio = Dio(BaseOptions(baseUrl: apiBaseUrl))
      ..httpClientAdapter = adapter
      ..interceptors.add(DeviceIdInterceptor(() async => 'device-id'));

    await dio.get<void>('health');

    expect(adapter.requestOptions?.headers['X-Device-Id'], 'device-id');
    dio.close();
  });
}

class _CapturingAdapter implements HttpClientAdapter {
  RequestOptions? requestOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestOptions = options;
    return ResponseBody.fromString('{}', 200);
  }

  @override
  void close({bool force = false}) {}
}
