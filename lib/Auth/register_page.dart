import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../appConfig.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  bool isLoading = false;

  final _focusFullName = FocusNode();
  final _focusEmail = FocusNode();
  final _focusPassword = FocusNode();

  final _controllerFullName = TextEditingController();
  final _controllerEmail = TextEditingController();
  final _controllerPassword = TextEditingController();

  // ========================== SHOW MESSAGE ==========================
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

  // ========================== REGISTER API ==========================
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      final now = DateTime.now();
      final formatTime =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final response = await http.post(
        Uri.parse('${AppConfig.baseURL}/register'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "usernameDTO": _controllerFullName.text.trim(),
          "emailDTO": _controllerEmail.text.trim(),
          "passwordDTO": _controllerPassword.text.trim(),
          "dateCreateDTO": formatTime,
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage("Register successful");
        Navigator.pushReplacementNamed(
          context,
          '/addInformation',
          arguments: _controllerEmail.text.trim(),
        );

        _controllerFullName.clear();
        _controllerEmail.clear();
        _controllerPassword.clear();
      } else if (response.statusCode == 409) {
        final msg = jsonDecode(response.body)['Message'];
        showMessage(msg, isError: true);
      } else {
        showMessage("Register failed (${response.statusCode})", isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      showMessage("Connection failed: Server Error", isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    _controllerFullName.dispose();
    _controllerEmail.dispose();
    _controllerPassword.dispose();
    _focusFullName.dispose();
    _focusEmail.dispose();
    _focusPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 100),
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Rei",
                      style: TextStyle(fontSize: 35, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "App",
                      style: TextStyle(fontSize: 35, fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _controllerFullName,
                        focusNode: _focusFullName,
                        onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_focusEmail),
                        decoration: _inputDecoration("Full name"),
                        validator: (v) => v == null || v.isEmpty ? "Full name required" : null,
                      ),
                      const SizedBox(height: 10),

                      TextFormField(
                        controller: _controllerEmail,
                        focusNode: _focusEmail,
                        onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_focusPassword),
                        decoration: _inputDecoration("Email"),
                        validator: (v) {
                          if (v == null || v.isEmpty) return "Email required";
                          if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) {
                            return "Enter valid email";
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),

                      TextFormField(
                        controller: _controllerPassword,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _register(),
                        decoration: InputDecoration(
                          labelText: "Password",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return "Password required";
                          if (v.length < 6) return "Min 6 characters";
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 45),
                  ),
                  onPressed: isLoading ? null : _register,
                  child: isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                      : const Text("Register"),
                ),

                TextButton(
                  onPressed: () => Navigator.pushNamed(context, '/login'),
                  child: const Text("Login", style: TextStyle(color: Colors.blue)),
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