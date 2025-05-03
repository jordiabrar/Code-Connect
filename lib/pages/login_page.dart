// lib/pages/login_page.dart

import 'package:flutter/material.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:rpl/data/db_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({Key? key}) : super(key: key);

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscureText = true;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final db = DBProvider.db;
    final input = _userCtrl.text.trim();
    final password = _passCtrl.text;

    // Cari user berdasarkan username atau email
    final query = db.select(db.users)
      ..where((u) => u.username.equals(input) | u.email.equals(input));
    final user = await query.getSingleOrNull();

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User tidak ditemukan')),
      );
      return;
    }

    if (user.password != password) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password salah')),
      );
      return;
    }

    // Simpan sesi login
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('loggedInUserId', user.id);
    await prefs.setString('userType', user.userType);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Login berhasil!')),
    );

    // Arahkan ke MainScreen (bottom navigation)
    Navigator.pushReplacementNamed(context, '/main');
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Ilustrasi atas
              SizedBox(
                height: mq.height * 0.25,
                child: Image.asset(
                  'assets/Managersupervisor.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 24),

              // Judul
              const Text(
                'Login',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),

              // Form login
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Username / Email
                    TextFormField(
                      controller: _userCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Username or Email',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v != null && v.isNotEmpty) ? null : 'Harus diisi',
                    ),
                    const SizedBox(height: 16),

                    // Password
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: _obscureText,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureText
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () =>
                              setState(() => _obscureText = !_obscureText),
                        ),
                      ),
                      validator: (v) => (v != null && v.length >= 6)
                          ? null
                          : 'Minimal 6 karakter',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Tombol Login
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Login', style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(height: 16),

              // Link ke SignUp
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account? "),
                  GestureDetector(
                    onTap: () =>
                        Navigator.pushReplacementNamed(context, '/signup'),
                    child: const Text(
                      'Create Now!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  )
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
