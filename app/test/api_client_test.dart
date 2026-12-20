import 'dart:io';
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

  test(
    'requests a presigned media URL with its type and storage key',
    () async {
      final adapter = _CapturingAdapter(
        responseBody:
            '{"url":"https://media.example/audio.m4a","expires_in":300}',
      );
      final dio = Dio(BaseOptions(baseUrl: apiBaseUrl))
        ..httpClientAdapter = adapter;

      final url = await ApiClient(dio).getMediaUrl(
        'recipe-id',
        type: 'clean_audio',
        key: 'devices/device/recipes/recipe-id/clean/audio.wav',
      );

      expect(url, 'https://media.example/audio.m4a');
      expect(
        adapter.requestOptions?.path,
        contains('recipes/recipe-id/media-url'),
      );
      expect(adapter.requestOptions?.queryParameters, {
        'type': 'clean_audio',
        'key': 'devices/device/recipes/recipe-id/clean/audio.wav',
      });
      dio.close();
    },
  );

  test('sends an optional video as the video multipart field', () async {
    final directory = await Directory.systemTemp.createTemp('oldbowl-upload-');
    addTearDown(() => directory.delete(recursive: true));
    final audio = File('${directory.path}${Platform.pathSeparator}audio.m4a');
    final video = File('${directory.path}${Platform.pathSeparator}video.mov');
    await audio.writeAsBytes([1]);
    await video.writeAsBytes([2]);
    final adapter = _CapturingAdapter(
      responseBody: '{"recipe_id":"recipe-id","job_id":"job-id"}',
    );
    final dio = Dio(BaseOptions(baseUrl: apiBaseUrl))
      ..httpClientAdapter = adapter;

    await ApiClient(dio).createRecipe(
      audioPath: audio.path,
      videoPath: video.path,
      language: 'en',
    );

    final form = adapter.requestOptions?.data as FormData;
    expect(form.files.map((file) => file.key), contains('video'));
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
    await requestStream?.drain<void>();
    return ResponseBody.fromString(
      responseBody,
      statusCode,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
