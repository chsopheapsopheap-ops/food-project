import 'package:flutter/material.dart';

import 'services/admin_data_service.dart';
import 'screens/login_page.dart';
import 'services/auth_service.dart';
import 'services/database_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Restore saved accounts and orders before the first screen is shown.
  await DatabaseService.instance.load();
  await AuthService.instance.load();
  await AdminDataService.instance.load();
  runApp(const KhmerEatsApp());
}

/// KhmerEatsApp — application root.
/// (EN) Themed entry point of the Khmer Eats Cambodian food point-of-sale app.
/// (KH) ចំណុចចូលនៃកម្មវិធី Khmer Eats POS អាហារខ្មែរ ដែលមាន theme រួចជាស្រេច។
class KhmerEatsApp extends StatelessWidget {
  const KhmerEatsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Khmer Eats',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const LoginPage(),
    );
  }

  /// (EN) Warm colour palette shared by every screen — fits Cambodian food.
  /// (KH) ពណ៌ក្តៅៗដែលប្រើដូចគ្នានៅគ្រប់ទំព័រ — សមស្របនឹងអាហារខ្មែរ។
  ThemeData _buildTheme() {
    const coffeeBrown = Color(0xFF6F4E37);
    const cream = Color(0xFFFFF8F0);

    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: coffeeBrown,
        primary: coffeeBrown,
        secondary: const Color(0xFFC58B3F),
        surface: cream,
      ),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: cream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: Color(0xFF3E2723),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: coffeeBrown,
        contentTextStyle: TextStyle(color: Colors.white),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: coffeeBrown,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: cream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
        ),
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: Color(0xFF3E2723),
        ),
        contentTextStyle: TextStyle(fontSize: 13.5, color: Color(0xFF9E8B7A)),
      ),
    );
  }
}
