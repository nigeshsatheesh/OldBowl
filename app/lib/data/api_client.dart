import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8000/api/v1',
);

final deviceIdStoreProvider = Provider<DeviceIdStore>(
  (ref) => DeviceIdStore(const FlutterSecureStorage()),
);

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(baseUrl: apiBaseUrl));
  dio.interceptors.add(
    DeviceIdInterceptor(ref.read(deviceIdStoreProvider).getOrCreate),
  );
  ref.onDispose(dio.close);
  return dio;
});

class DeviceIdStore {
  DeviceIdStore(this._storage, {this._uuid = const Uuid()});

  static const _storageKey = 'device_id';

  final FlutterSecureStorage _storage;
  final Uuid _uuid;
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
    final storedId = await _storage.read(key: _storageKey);
    if (storedId != null && storedId.isNotEmpty) {
      return storedId;
    }

    final deviceId = _uuid.v4();
    await _storage.write(key: _storageKey, value: deviceId);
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
