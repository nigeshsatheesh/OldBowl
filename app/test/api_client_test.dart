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

  test('maps the backend error envelope to ApiException', () async {
    final adapter = _CapturingAdapter(
      statusCode: 422,
      responseBody:
          '{"error":{"code":"VALIDATION_ERROR","message":"Invalid recipe."}}',
    );
    final dio = Dio(BaseOptions(baseUrl: apiBaseUrl))
      ..httpClientAdapter = adapter;

    await expectLater(
      ApiClient(dio).getRecipe('invalid'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.code, 'code', 'VALIDATION_ERROR')
            .having((error) => error.message, 'message', 'Invalid recipe.')
            .having((error) => error.statusCode, 'statusCode', 422),
      ),
    );
    dio.close();
  });
}

class _CapturingAdapter implements HttpClientAdapter {
  _CapturingAdapter({this.statusCode = 200, this.responseBody = '{}'});

  final int statusCode;
  final String responseBody;
  RequestOptions? requestOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestOptions = options;
    return ResponseBody.fromString(responseBody, statusCode);
  }

  @override
  void close({bool force = false}) {}
}
