import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'dashboard_page.dart';
import 'register_page.dart';

/// LoginPage — the first screen the user sees.
/// (EN) A Cambodian food themed sign-in form validated against AuthService. The
///      default admin account is pre-filled; new staff can register from here too.
/// (KH) ទំព័រចូលប្រើ មានរចនាប័ទ្មម្ហូបខ្មែរ ផ្ទៀងផ្ទាត់តាម AuthService។ គណនី admin ដើម
///      ត្រូវបានបំពេញរួច ហើយបុគ្គលិកថ្មីអាចចុះឈ្មោះនៅទីនេះបានផងដែរ។
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(
    text: AuthService.defaultAdminEmail,
  );
  final _passwordController = TextEditingController(
    text: AuthService.defaultAdminPassword,
  );

  bool _obscurePassword = true;
  bool _isLoading = false;

  /// Error message coming back from AuthService (wrong password, etc.).
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// (EN) Validate the form, check the credentials, then open the dashboard.
  /// (KH) ផ្ទៀងផ្ទាត់ទម្រង់ ពិនិត្យព័ត៌មានចូលប្រើ រួចបើកផ្ទាំង dashboard។
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    final error = await AuthService.instance.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );

    setState(() {
      _isLoading = false;
      _errorMessage = error;
    });

    if (error != null || !mounted) return;
    _goToDashboard();
  }

  /// (EN) Open the "create account" screen; sign in the new user when done.
  /// (KH) បើកទំព័រចុះឈ្មោះ ហើយចូលប្រើដោយគណនីថ្មីបន្ទាប់ពីបង្កើតរួច។
  Future<void> _openRegister() async {
    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const RegisterPage()));

    if (created == true && mounted) _goToDashboard();
  }

  void _goToDashboard() {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const DashboardPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHero(),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 30),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Welcome back',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF3E2723),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Sign in to start taking orders.',
                      style: TextStyle(fontSize: 14, color: Color(0xFF9E8B7A)),
                    ),
                    const SizedBox(height: 24),
                    _buildEmailField(),
                    const SizedBox(height: 16),
                    _buildPasswordField(),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      _buildErrorBanner(_errorMessage!),
                    ],
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {},
                        child: const Text(
                          'Forgot password?',
                          style: TextStyle(
                            color: Color(0xFF6F4E37),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _buildLoginButton(),
                    const SizedBox(height: 14),
                    _buildCreateAccountButton(),
                    const SizedBox(height: 20),
                    _buildDemoHint(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// (EN) Red banner showing the error returned by AuthService.
  /// (KH) បដាពណ៌ក្រហម បង្ហាញសារកំហុសពី AuthService។
  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFBEAEA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: Color(0xFFD9534F),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFFD9534F)),
            ),
          ),
        ],
      ),
    );
  }

  /// (EN) Secondary action that opens the registration screen.
  /// (KH) ប៊ូតុងបន្ទាប់បន្សំ សម្រាប់បើកទំព័រចុះឈ្មោះ។
  Widget _buildCreateAccountButton() {
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        onPressed: _isLoading ? null : _openRegister,
        icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
        label: const Text(
          'Create account',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF6F4E37),
          side: const BorderSide(color: Color(0xFFE0D2C3)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  /// (EN) Reminder of the built-in administrator credentials.
  /// (KH) ការរំលឹកអំពីព័ត៌មានចូលប្រើរបស់ admin ដែលមានស្រាប់។
  Widget _buildDemoHint() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1E3D3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFFB08D6A)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Admin: ${AuthService.defaultAdminEmail} / '
              '${AuthService.defaultAdminPassword}',
              style: TextStyle(fontSize: 12, color: Color(0xFF8A705A)),
            ),
          ),
        ],
      ),
    );
  }

  /// (EN) Big rounded photo header with the shop logo and name.
  /// (KH) ផ្នែករូបភាពធំខាងលើ ជាមួយ logo និងឈ្មោះហាង។
  Widget _buildHero() {
    return SizedBox(
      height: 300,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final photoWidth = (constraints.maxWidth * 0.48).clamp(150.0, 320.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF6F4E37), Color(0xFF3E2723)],
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: photoWidth,
                child: ClipRRect(
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(38),
                  ),
                  child: Image.asset(
                    'assets/images/khmer_food_hero.jpg',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -0.05),
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Icon(
                        Icons.restaurant_rounded,
                        size: 72,
                        color: Color(0x66FFFFFF),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        stops: const [0, 0.45, 0.72, 1],
                        colors: [
                          const Color(0xFF3E2723),
                          const Color(0xFF3E2723),
                          const Color(0xCC3E2723),
                          const Color(0x003E2723),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: photoWidth * 0.42,
                bottom: 26,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.restaurant_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Khmer Eats',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Point of Sale & Order Manager',
                      style: TextStyle(fontSize: 13.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      decoration: _inputDecoration(
        label: 'Email or username',
        icon: Icons.alternate_email_rounded,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) return 'Email is required';
        if (!value.contains('@')) return 'Enter a valid email';
        return null;
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      decoration:
          _inputDecoration(
            label: 'Password',
            icon: Icons.lock_outline_rounded,
          ).copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: const Color(0xFFB5A79A),
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Password is required';
        if (value.length < 4) return 'Password is too short';
        return null;
      },
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _login,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6F4E37),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : const Text(
                'Sign In',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
      ),
    );
  }

  /// (EN) Shared rounded style for both text fields.
  /// (KH) រចនាប័ទ្មរួមសម្រាប់ប្រអប់បញ្ចូលអក្សរទាំងពីរ។
  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFFB5A79A)),
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(color: Color(0xFF9E8B7A)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFF0E4D6)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF6F4E37), width: 1.6),
      ),
    );
  }
}
