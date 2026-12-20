import 'dart:async';

import '../models/user.dart';
import 'api_client.dart';
import 'database_service.dart';
import 'storage_service.dart';

/// AuthService — accounts and the signed-in session.
/// (EN) Accounts live in MySQL through the PHP API. Each device also keeps a
///      local copy, so signing in still works when the backend is switched off;
///      anything created offline is pushed to MySQL as soon as it is reachable.
/// (KH) គណនីរក្សាទុកក្នុង MySQL តាមរយៈ PHP API។ ឧបករណ៍ក៏រក្សាច្បាប់ចម្លងមួយដែរ
///      ដូច្នេះការចូលប្រើនៅតែដំណើរការពេល backend បិទ។
class AuthService {
  AuthService._internal();

  /// Global instance used by the login, register and dashboard screens.
  static final AuthService instance = AuthService._internal();

  /// (EN) Built-in administrator account shipped with the app.
  /// (KH) គណនី admin ដែលមានស្រាប់ក្នុងកម្មវិធី។
  static const String defaultAdminEmail = 'sopheaktra@123';
  static const String defaultAdminPassword = '123456';

  final List<User> _users = <User>[];
  User? _currentUser;
  bool _seeded = false;

  /// (EN) The signed-in user, or null when nobody is logged in.
  /// (KH) អ្នកប្រើដែលកំពុងចូល ឬ null ពេលគ្មាននរណាចូល។
  User? get currentUser => _currentUser;

  bool get isSignedIn => _currentUser != null;

  /// (EN) Load every stored account, then deliver anything created offline.
  /// (KH) ផ្ទុកគណនីទាំងអស់ បន្ទាប់មកបញ្ជូនអ្វីដែលបង្កើតពេល offline។
  Future<void> load() async {
    _seeded = true;

    final rows = await StorageService.instance.readRows(
      StorageService.usersKey,
    );
    _users
      ..clear()
      ..addAll(rows.map(User.fromMap));

    final beforeAdmin = _users.length;
    _addDefaultAdmin();
    // First run: save the seeded admin so it lives in the local copy too.
    if (_users.length != beforeAdmin) await _persist();

    unawaited(_flushPendingRegistrations());
  }

  /// (EN) Write every account back to the device (one row per user).
  /// (KH) សរសេរគណនីទាំងអស់ត្រលប់ទៅឧបករណ៍វិញ (មួយ row ក្នុងមួយអ្នកប្រើ)។
  Future<void> _persist() async {
    await StorageService.instance.writeRows(
      StorageService.usersKey,
      _users.map((user) => user.toMap()).toList(),
    );
  }

  /// (EN) Add the built-in administrator when it is not already registered.
  /// (KH) បន្ថែមគណនី admin ដើម ប្រសិនបើមិនទាន់មាន។
  void _addDefaultAdmin() {
    final exists = _users.any(
      (user) => user.email.toLowerCase() == defaultAdminEmail.toLowerCase(),
    );
    if (exists) return;

    _users.add(
      const User(
        name: 'Sopheaktra',
        email: defaultAdminEmail,
        password: defaultAdminPassword,
        role: 'Admin',
      ),
    );
  }

  /// (EN) Seed the default admin once, lazily (used when load() is not called).
  /// (KH) បង្កើតគណនី admin ដើមម្តងប៉ុណ្ណោះ។
  void _seed() {
    if (_seeded) return;
    _seeded = true;
    _addDefaultAdmin();
  }

  /// (EN) Every registered account (admin first).
  /// (KH) គណនីទាំងអស់ដែលបានចុះឈ្មោះ (admin នៅដើម)។
  List<User> getUsers() {
    _seed();
    return List.unmodifiable(_users);
  }

  /// (EN) Validate credentials in MySQL, falling back to the local copy when
  ///      the backend cannot be reached.
  ///      Returns null on success, otherwise a human readable error message.
  /// (KH) ផ្ទៀងផ្ទាត់ជាមួយ MySQL ហើយប្រើច្បាប់ចម្លងក្នុងឧបករណ៍ ពេល backend បិទ។
  ///      ត្រលប់ null ពេលជោគជ័យ។
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    _seed();
    final trimmed = email.trim();

    final result = await ApiClient.instance.login(
      email: trimmed,
      password: password,
    );

    if (result.isOk) {
      final user = result.value!;
      // Cache the account (and password) so this device can sign in offline.
      _remember(user);
      await _persist();
      _openSession(user);
      await DatabaseService.instance.syncOrders(
        email: user.email,
        includeAll: user.role.toLowerCase() == 'admin',
        adminPassword: user.role.toLowerCase() == 'admin' ? password : '',
      );
      return null;
    }

    if (result.isOffline) {
      final match = _findByEmail(trimmed);
      if (match == null) {
        return 'No account found for "$trimmed"';
      }
      if (match.password != password) {
        return 'Incorrect password. Please try again.';
      }
      _openSession(match);
      return null;
    }

    return result.error ?? 'Sign in failed. Please try again.';
  }

  /// (EN) Create an account locally and mirror it into MySQL.
  ///      Returns null on success, otherwise an error message.
  /// (KH) បង្កើតគណនីក្នុងឧបករណ៍ ហើយចម្លងទៅ MySQL។ ត្រលប់ null ពេលជោគជ័យ។
  Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _seed();

    final trimmedEmail = email.trim();
    if (_findByEmail(trimmedEmail) != null) {
      return 'That email already has an account.';
    }

    final user = User(
      name: name.trim(),
      email: trimmedEmail,
      password: password,
      role: 'Cashier',
    );

    _users.add(user);
    await _persist();
    _openSession(user);

    final result = await ApiClient.instance.register(
      name: user.name,
      email: user.email,
      password: password,
      role: 'Cashier',
    );
    // Remember it for later when the backend is switched off.
    if (result.isOffline) await _queuePendingRegistration(user);

    return null;
  }

  /// (EN) Close the session (used by the dashboard logout button).
  /// (KH) បិទ session (ប្រើដោយប៊ូតុង logout នៅ dashboard)។
  void signOut() {
    _currentUser = null;
    DatabaseService.instance.setActiveUser(null);
  }

  /// (EN) Make the account known on this device (newest details win).
  /// (KH) ចងចាំគណនីក្នុងឧបករណ៍នេះ។
  void _remember(User user) {
    _users.removeWhere(
      (existing) => existing.email.toLowerCase() == user.email.toLowerCase(),
    );
    _users.add(user);
  }

  void _openSession(User user) {
    _currentUser = user;
    // History and reports now show only this account's own sales.
    DatabaseService.instance.setActiveUser(user);
  }

  Future<void> _queuePendingRegistration(User user) async {
    final storage = StorageService.instance;
    final rows = await storage.readRows(StorageService.pendingUsersKey);
    rows.removeWhere((row) => row['email'] == user.email);
    rows.add(user.toMap());
    await storage.writeRows(StorageService.pendingUsersKey, rows);
  }

  /// (EN) Send offline registrations to MySQL once it is reachable again.
  /// (KH) បញ្ជូនគណនីដែលបង្កើតពេល offline ទៅ MySQL ពេលភ្ជាប់បានវិញ។
  Future<void> _flushPendingRegistrations() async {
    final storage = StorageService.instance;
    final rows = await storage.readRows(StorageService.pendingUsersKey);
    if (rows.isEmpty) return;
    if (!await ApiClient.instance.ping()) return;

    final remaining = <Map<String, dynamic>>[];
    for (final row in rows) {
      final result = await ApiClient.instance.register(
        name: row['name'] as String? ?? '',
        email: row['email'] as String? ?? '',
        password: row['password'] as String? ?? '',
        role: row['role'] as String? ?? 'Cashier',
      );
      // Keep only what still could not be delivered.
      if (result.isOffline) remaining.add(row);
    }
    await storage.writeRows(StorageService.pendingUsersKey, remaining);
  }

  User? _findByEmail(String email) {
    final needle = email.trim().toLowerCase();
    for (final user in _users) {
      if (user.email.toLowerCase() == needle) return user;
    }
    return null;
  }
}
