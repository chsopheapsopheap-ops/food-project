import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/order.dart';
import '../models/user.dart';

/// Result of a call that can fail because the backend is unreachable.
/// (KH) លទ្ធផលនៃការហៅ API ដែលអាចបរាជ័យ ពេល backend មិនអាចភ្ជាប់បាន។
class ApiResult<T> {
  const ApiResult.ok(this.value)
    : error = null,
      statusCode = 200,
      reachable = true;

  const ApiResult.error(this.error, {this.statusCode = 400})
    : value = null,
      reachable = true;

  const ApiResult.offline()
    : value = null,
      error = null,
      statusCode = 0,
      reachable = false;

  final T? value;
  final String? error;
  final int statusCode;
  final bool reachable;

  bool get isOk => value != null;
  bool get isOffline => !reachable;
}

/// ApiClient — talks to the Khmer Eats PHP API (which owns the MySQL data).
/// (EN) Every call is fail-safe: when the backend is switched off the result is
///      `offline` instead of an exception, so the app keeps working from its
///      local cache and syncs later.
/// (KH) រាល់ការហៅមានសុវត្ថិភាព៖ បើ backend បិទ លទ្ធផលជា `offline` ជំនួសឱ្យ error
///      ដូច្នេះកម្មវិធីបន្តដំណើរការពី cache ក្នុងឧបករណ៍ ហើយ sync ពេលក្រោយ។
class ApiClient {
  ApiClient._internal();

  /// Global instance used by AuthService and DatabaseService.
  static final ApiClient instance = ApiClient._internal();

  /// Base URL of the PHP API. Override at build time with
  /// `--dart-define=KHMER_EATS_API_BASE=http://host:port/api`.
  static const String baseUrl = String.fromEnvironment(
    'KHMER_EATS_API_BASE',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  /// Turn off to skip all network calls (used by unit tests).
  bool enabled = true;

  static const Duration _timeout = Duration(seconds: 4);

  /// (EN) True when the backend answers.
  /// (KH) ពិត បើ backend ឆ្លើយតប។
  Future<bool> ping() async {
    if (!enabled) return false;
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/ping.php'))
          .timeout(_timeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// (EN) Verify credentials against MySQL.
  /// (KH) ផ្ទៀងផ្ទាត់ព័ត៌មានចូលប្រើជាមួយ MySQL។
  Future<ApiResult<User>> login({
    required String email,
    required String password,
  }) async {
    final response = await _send('POST', '/login.php', {
      'email': email,
      'password': password,
    });
    if (response.isOffline) return const ApiResult.offline();
    if (!response.isOk) return ApiResult.error(response.error);

    final user = response.data['user'] as Map<String, dynamic>;
    return ApiResult.ok(
      User(
        name: user['name'] as String? ?? '',
        email: user['email'] as String? ?? email,
        // Kept locally so this device can sign in while offline.
        password: password,
        role: user['role'] as String? ?? 'Cashier',
      ),
    );
  }

  /// (EN) Create an account in MySQL.
  /// (KH) បង្កើតគណនីក្នុង MySQL។
  Future<ApiResult<bool>> register({
    required String name,
    required String email,
    required String password,
    String role = 'Cashier',
  }) async {
    final response = await _send('POST', '/register.php', {
      'name': name,
      'email': email,
      'password': password,
      'role': role,
    });
    if (response.isOffline) return const ApiResult.offline();
    if (!response.isOk) {
      return ApiResult.error(response.error, statusCode: response.statusCode);
    }
    return const ApiResult.ok(true);
  }

  /// (EN) Orders stored in MySQL for one account, as raw rows.
  /// (KH) ការបញ្ជាទិញក្នុង MySQL សម្រាប់គណនីមួយ ជា row ដើម។
  Future<ApiResult<List<Map<String, dynamic>>>> fetchOrderRows({
    required String email,
    bool includeAll = false,
    String adminPassword = '',
  }) async {
    final scope = includeAll
        ? '&scope=all&adminEmail=${Uri.encodeQueryComponent(email)}'
        : '';
    final response = await _send(
      'GET',
      '/orders.php?email=${Uri.encodeQueryComponent(email)}$scope',
      null,
      includeAll
          ? {'X-Admin-Email': email, 'X-Admin-Password': adminPassword}
          : null,
    );
    if (response.isOffline) return const ApiResult.offline();
    if (!response.isOk) return ApiResult.error(response.error);

    final rows = response.data['orders'];
    if (rows is! List) return const ApiResult.ok(<Map<String, dynamic>>[]);
    return ApiResult.ok(
      rows
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList(),
    );
  }

  /// (EN) Save one completed order (ignored by the server if already stored).
  /// (KH) រក្សាទុកការបញ្ជាទិញមួយ (server មិនរក្សាទុកស្ទួន)។
  Future<ApiResult<bool>> pushOrder(Order order) async {
    final response = await _send('POST', '/orders.php', {
      'invoice': order.id,
      'userEmail': order.userEmail,
      'subtotal': order.subtotal,
      'tax': order.tax,
      'total': order.total,
      'paymentMethod': order.paymentMethod,
      'cashier': order.cashier,
      'customerName': order.customerName,
      'customerPhone': order.customerPhone,
      'createdAt': order.createdAt.toIso8601String(),
      'items': order.items
          .map(
            (item) => {
              'productId': item.product.id,
              'productName': item.product.name,
              'price': item.product.price,
              'quantity': item.quantity,
            },
          )
          .toList(),
    });
    if (response.isOffline) return const ApiResult.offline();
    if (!response.isOk) return ApiResult.error(response.error);
    return const ApiResult.ok(true);
  }

  /// (EN) Perform the HTTP call and turn any problem into an ApiResult.
  /// (KH) ធ្វើការហៅ HTTP ហើយបំលែងបញ្ហាទៅជា ApiResult។
  Future<_ApiResponse> _send(
    String method,
    String path, [
    Map<String, dynamic>? payload,
    Map<String, String>? headers,
  ]) async {
    if (!enabled) return const _ApiResponse.offline();

    try {
      final uri = Uri.parse('$baseUrl$path');
      final http.Response response = method == 'GET'
          ? await http.get(uri, headers: headers).timeout(_timeout)
          : await http
                .post(
                  uri,
                  headers: {'Content-Type': 'application/json', ...?headers},
                  body: jsonEncode(payload ?? const {}),
                )
                .timeout(_timeout);

      Map<String, dynamic> data = const {};
      if (response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) data = Map<String, dynamic>.from(decoded);
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return _ApiResponse.ok(data, response.statusCode);
      }
      return _ApiResponse.error(
        data['error'] as String? ?? 'Request failed.',
        response.statusCode,
      );
    } catch (_) {
      return const _ApiResponse.offline();
    }
  }
}

/// Internal envelope returned by [ApiClient._send].
class _ApiResponse {
  const _ApiResponse.ok(this.data, this.statusCode)
    : error = null,
      reachable = true;

  const _ApiResponse.error(this.error, this.statusCode)
    : data = const {},
      reachable = true;

  const _ApiResponse.offline()
    : data = const {},
      error = null,
      statusCode = 0,
      reachable = false;

  final Map<String, dynamic> data;
  final String? error;
  final int statusCode;
  final bool reachable;

  bool get isOk => reachable && error == null;
  bool get isOffline => !reachable;
}
