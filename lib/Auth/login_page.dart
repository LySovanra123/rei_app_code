import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../appConfig.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _controllerEmail = TextEditingController();
  final _controllerPassword = TextEditingController();

  bool _obscurePassword = true;
  bool isLoading = false;

  // ====================== SHOW MESSAGE ======================
  void showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ====================== LOGIN API ========================
  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    final email = _controllerEmail.text.trim();
    final password = _controllerPassword.text.trim();

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseURL}/login'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "emailDTO": email,
          "passwordDTO": password,
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

        final emailArg = data['emailDTO'] ?? email;
        final fullName = data['usernameDTO'] ?? '';

        Uint8List? imageBytes;
        final profileData = data['profileDTO'];
        if (profileData != null && profileData.toString().isNotEmpty) {
          try {
            imageBytes = base64Decode(profileData);
          } catch (e) {
            debugPrint("Profile image decode error: $e");
          }
        }

        showMessage("Login successful");
        Navigator.pushReplacementNamed(
          context,
          '/home',
          arguments: {
            'email': emailArg,
            'fullName': fullName,
            'profile': imageBytes,
          },
        );
      } else {
        String msg = "Login failed";
        try {
          final errorData = jsonDecode(response.body);
          msg = errorData['Message'] ?? msg;
        } catch (_) {}
        showMessage(msg, isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      showMessage("Server error: $e", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    _controllerEmail.dispose();
    _controllerPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: const [
            Text("Rei", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 35)),
            Text("App", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 35, color: Colors.blue)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 100),
            child: Column(
              children: [
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _controllerEmail,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration("Email"),
                        validator: (value) => value == null || value.isEmpty ? "Email required" : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _controllerPassword,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _login(),
                        decoration: InputDecoration(
                          labelText: "Password",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        validator: (value) =>
                        value == null || value.length < 6 ? "Min 6 characters" : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 40),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isLoading ? null : _login,
                  child: isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                      : const Text("Login"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
    );
  }
}