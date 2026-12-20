import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'models/models.dart';

const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000/api/v1',
);

final deviceIdStoreProvider = Provider<DeviceIdStore>((ref) => DeviceIdStore());

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(baseUrl: apiBaseUrl));
  dio.interceptors.add(
    DeviceIdInterceptor(ref.read(deviceIdStoreProvider).getOrCreate),
  );
  ref.onDispose(dio.close);
  return dio;
});

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(dioProvider)),
);

class DeviceIdStore {
  DeviceIdStore({Future<SharedPreferences> Function()? loadPreferences})
    : _loadPreferences = loadPreferences ?? SharedPreferences.getInstance;

  static const _storageKey = 'device_id';

  final Future<SharedPreferences> Function() _loadPreferences;
  final Uuid _uuid = const Uuid();
  Future<String>? _deviceIdFuture;

  Future<String> getOrCreate() async {
    final pending = _deviceIdFuture ??= _readOrCreate();
    try {
      return await pending;
    } catch (_) {
      if (identical(_deviceIdFuture, pending)) {
        _deviceIdFuture = null;
      }
      rethrow;
    }
  }

  Future<String> _readOrCreate() async {
    final preferences = await _loadPreferences();
    final storedId = preferences.getString(_storageKey);
    if (storedId != null && storedId.isNotEmpty) return storedId;

    final deviceId = _uuid.v4();
    final saved = await preferences.setString(_storageKey, deviceId);
    if (!saved) {
      throw StateError('Could not persist the device ID.');
    }
    return deviceId;
  }
}

class DeviceIdInterceptor extends Interceptor {
  DeviceIdInterceptor(this._loadDeviceId);

  final Future<String> Function() _loadDeviceId;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      options.headers['X-Device-Id'] = await _loadDeviceId();
      handler.next(options);
    } catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
  });

  final String code;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException($code): $message';
}

class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<List<RecipeSummary>> getRecipes() => _request(() async {
    final json = await _dio.get<JsonMap>('recipes');
    final items = (json.data!['items'] as List)
        .map((item) => RecipeSummary.fromJson(item as JsonMap))
        .toList();
    return items;
  });

  Future<Recipe> getRecipe(String id) => _request(
    () async => Recipe.fromJson((await _dio.get<JsonMap>('recipes/$id')).data!),
  );

  Future<Recipe> getDemoRecipe() => _request(
    () async =>
        Recipe.fromJson((await _dio.get<JsonMap>('recipes/demo')).data!),
  );

  Future<Recipe> getDemoCombinedRecipe() => _request(
    () async => Recipe.fromJson(
      (await _dio.get<JsonMap>('recipes/demo-combined')).data!,
    ),
  );

  Future<String> getMediaUrl(
    String recipeId, {
    required String type,
    required String key,
  }) => _request(() async {
    final response = await _dio.get<JsonMap>(
      'recipes/$recipeId/media-url',
      queryParameters: {'type': type, 'key': key},
    );
    return response.data!['url'] as String;
  });

  Future<Recipe> patchRecipe(String id, JsonMap patch) => _request(
    () async => Recipe.fromJson(
      (await _dio.patch<JsonMap>('recipes/$id', data: patch)).data!,
    ),
  );

  Future<void> deleteRecipe(String id) => _request(() async {
    await _dio.delete<void>('recipes/$id');
  });

  Future<Recipe> resolveUncertainty(
    String recipeId,
    String uncertaintyId, {
    required String action,
    String? optionId,
    Quantity? custom,
  }) => _request(
    () async => Recipe.fromJson(
      (await _dio.patch<JsonMap>(
        'recipes/$recipeId/uncertainties/$uncertaintyId',
        data: {
          'action': action,
          'option_id': optionId,
          'custom': custom?.toJson(),
        },
      )).data!,
    ),
  );

  Future<RecipeProgress> getProgress(String recipeId) => _request(
    () async => RecipeProgress.fromJson(
      (await _dio.get<JsonMap>('recipes/$recipeId/progress')).data!,
    ),
  );

  Future<RecipeProgress> putProgress(
    String recipeId,
    RecipeProgress progress,
  ) => _request(
    () async => RecipeProgress.fromJson(
      (await _dio.put<JsonMap>(
        'recipes/$recipeId/progress',
        data: progress.toJson(),
      )).data!,
    ),
  );

  Future<ScaleResult> scale(String recipeId, {required int servings}) =>
      _request(
        () async => ScaleResult.fromJson(
          (await _dio.post<JsonMap>(
            'recipes/$recipeId/scale',
            data: {'servings': servings},
          )).data!,
        ),
      );

  Future<Recipe> translate(String recipeId, {required String targetLanguage}) =>
      _request(
        () async => Recipe.fromJson(
          (await _dio.post<JsonMap>(
            'recipes/$recipeId/translate',
            data: {'target_language': targetLanguage},
          )).data!,
        ),
      );

  Future<ChatReply> sendChat(
    String recipeId, {
    required String message,
    String? sessionId,
    String? photoPath,
    required String language,
  }) => _request(() async {
    final photo = photoPath == null
        ? null
        : await MultipartFile.fromFile(photoPath);
    final data = <String, dynamic>{
      'message': message,
      'language': language,
      'session_id': ?sessionId,
      'photo': ?photo,
    };
    final response = await _dio.post<JsonMap>(
      'recipes/$recipeId/chat',
      data: FormData.fromMap(data),
    );
    return ChatReply.fromJson(response.data!);
  });

  Future<CustomiseResult> customise(
    String recipeId, {
    required String preferencesText,
    required int servings,
  }) => _request(
    () async => CustomiseResult.fromJson(
      (await _dio.post<JsonMap>(
        'recipes/$recipeId/customise',
        data: {'preferences_text': preferencesText, 'servings': servings},
      )).data!,
    ),
  );

  Future<SubstitutionResult> getSubstitutions(
    String recipeId, {
    required String ingredientId,
    required String reason,
  }) => _request(
    () async => SubstitutionResult.fromJson(
      (await _dio.post<JsonMap>(
        'recipes/$recipeId/substitutions',
        data: {'ingredient_id': ingredientId, 'reason': reason},
      )).data!,
    ),
  );

  Future<JsonMap> createRecipe({
    String? audioPath,
    String? videoPath,
    required String language,
    String? title,
  }) => _request(() async {
    if ((audioPath == null || audioPath.isEmpty) &&
        (videoPath == null || videoPath.isEmpty)) {
      throw ArgumentError('An audio or video file is required.');
    }
    final data = <String, dynamic>{'language': language};
    if (title != null) data['title'] = title;
    if (audioPath != null) {
      data['audio'] = await MultipartFile.fromFile(audioPath);
    }
    if (videoPath != null) {
      data['video'] = await MultipartFile.fromFile(videoPath);
    }
    final response = await _dio.post<JsonMap>(
      'recipes',
      data: FormData.fromMap(data),
    );
    return response.data!;
  });

  Future<Job> getJob(String id) => _request(
    () async => Job.fromJson((await _dio.get<JsonMap>('jobs/$id')).data!),
  );

  Future<Job> retryJob(String id) => _request(
    () async =>
        Job.fromJson((await _dio.post<JsonMap>('jobs/$id/retry')).data!),
  );

  Future<User> getUser() => _request(
    () async => User.fromJson((await _dio.get<JsonMap>('users/me')).data!),
  );

  Future<User> putUser(User user) => _request(
    () async => User.fromJson(
      (await _dio.put<JsonMap>(
        'users/me',
        data: {
          'language': user.language,
          'preferences': user.preferences.toJson(),
        },
      )).data!,
    ),
  );

  Future<T> _request<T>(Future<T> Function() callback) async {
    try {
      return await callback();
    } on DioException catch (error) {
      throw _mapDioException(error);
    }
  }

  ApiException _mapDioException(DioException error) {
    final response = error.response;
    final data = response?.data;
    if (data is String) {
      try {
        return _exceptionFromJson(
          jsonDecode(data) as Map<String, dynamic>,
          response?.statusCode,
        );
      } on FormatException {
        // Fall through to the transport-level error below.
      } on TypeError {
        // Fall through to the transport-level error below.
      }
    } else if (data is Map) {
      return _exceptionFromJson(
        Map<String, dynamic>.from(data),
        response?.statusCode,
      );
    }

    return ApiException(
      code: response == null ? 'NETWORK_ERROR' : 'HTTP_ERROR',
      message: error.message ?? 'The request could not be completed.',
      statusCode: response?.statusCode,
    );
  }

  ApiException _exceptionFromJson(Map<String, dynamic> json, int? statusCode) {
    final envelope = json['error'];
    if (envelope is Map) {
      final error = Map<String, dynamic>.from(envelope);
      return ApiException(
        code: error['code'] as String? ?? 'INTERNAL',
        message: error['message'] as String? ?? 'The request failed.',
        statusCode: statusCode,
      );
    }
    return ApiException(
      code: statusCode == null ? 'NETWORK_ERROR' : 'HTTP_ERROR',
      message: 'The request could not be completed.',
      statusCode: statusCode,
    );
  }
}
