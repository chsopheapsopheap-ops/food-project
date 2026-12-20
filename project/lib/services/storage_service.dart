import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// StorageService — the app's persistent database.
/// (EN) A small JSON key-value store built on SharedPreferences. Accounts and
///      completed orders are written here, so they survive closing the app:
///      staff can sign in again later and the owner keeps the full sales history
///      and reports.
/// (KH) ជា database តូចដែលរក្សាទុកទិន្នន័យជា JSON។ គណនី និងការបញ្ជាទិញត្រូវរក្សាទុក
///      ដូច្នេះទិន្នន័យនៅរស់រានបន្ទាប់ពីបិទកម្មវិធី៖ បុគ្គលិកអាចចូលប្រើវិញ ហើយ
///      ម្ចាស់ហាងរក្សាប្រវត្តិលក់ និងរបាយការណ៍ទាំងអស់។
class StorageService {
  StorageService._internal();

  /// Global instance shared by AuthService and DatabaseService.
  static final StorageService instance = StorageService._internal();

  /// (EN) Name of each "table" kept on the device.
  /// (KH) ឈ្មោះតារាងនីមួយៗដែលរក្សាទុកក្នុងឧបករណ៍។
  static const String usersKey = 'khmer_eats_users';
  static const String ordersKey = 'khmer_eats_orders';
  static const String productsKey = 'khmer_eats_products';
  static const String productsInitializedKey =
      'khmer_eats_products_initialized';
  static const String orderSequenceKey = 'khmer_eats_order_sequence';

  /// (EN) Records created while the MySQL backend was unreachable, pushed to
  ///      the server as soon as it is back online.
  /// (KH) ទិន្នន័យដែលបង្កើតពេល backend មិនអាចភ្ជាប់ ហើយនឹងបញ្ជូនទៅ server ពេល online។
  static const String pendingUsersKey = 'khmer_eats_pending_users';
  static const String pendingOrdersKey = 'khmer_eats_pending_orders';

  /// (EN) Read a table as a list of JSON rows.
  ///      Returns an empty list when nothing is stored yet or storage is
  ///      unavailable (e.g. inside a unit test).
  /// (KH) អានតារាងមួយជាបញ្ជី JSON។ ត្រលប់បញ្ជីទទេ បើមិនទាន់មានទិន្នន័យ។
  Future<List<Map<String, dynamic>>> readRows(String key) async {
    final prefs = await _open();
    final raw = prefs?.getString(key);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Map<String, dynamic>>[];
      return decoded
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
    } catch (_) {
      // Corrupted entry — start from an empty table instead of crashing.
      return <Map<String, dynamic>>[];
    }
  }

  /// (EN) Replace a whole table with the given rows (one row = one record).
  /// (KH) ជំនួសតារាងទាំងមូលដោយ rows ដែលបានផ្តល់ (មួយ row មួយកំណត់ត្រា)។
  Future<void> writeRows(String key, List<Map<String, dynamic>> rows) async {
    final prefs = await _open();
    if (prefs == null) return;
    try {
      await prefs.setString(key, jsonEncode(rows));
    } catch (_) {
      // A failed write must never break checkout or sign-up.
    }
  }

  /// (EN) Read a single stored number (used for the invoice counter).
  /// (KH) អានលេខមួយដែលបានរក្សាទុក (សម្រាប់លេខវិក្កយបត្រ)។
  Future<int?> readInt(String key) async {
    final prefs = await _open();
    return prefs?.getInt(key);
  }

  Future<void> writeInt(String key, int value) async {
    final prefs = await _open();
    if (prefs == null) return;
    try {
      await prefs.setInt(key, value);
    } catch (_) {}
  }

  /// (EN) Open SharedPreferences, returning null when it is not available.
  /// (KH) បើក SharedPreferences ហើយត្រលប់ null បើមិនអាចប្រើបាន។
  Future<SharedPreferences?> _open() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }
}
