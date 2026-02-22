import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../appConfig.dart';

class PasswordChange extends StatefulWidget {
  final String email;

  const PasswordChange({super.key, required this.email});

  @override
  State<PasswordChange> createState() => _PasswordChangeState();
}

class _PasswordChangeState extends State<PasswordChange> {
  final _controllerEmail = TextEditingController();
  final _controllerPassword = TextEditingController();
  final _controllerNewPassword = TextEditingController();
  final _controllerConfirmPassword = TextEditingController();

  bool obPassword = true;
  bool obNewPassword = true;
  bool obConfirmPassword = true;

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _controllerEmail.text = widget.email;
  }

  @override
  void dispose() {
    _controllerEmail.dispose();
    _controllerPassword.dispose();
    _controllerNewPassword.dispose();
    _controllerConfirmPassword.dispose();
    super.dispose();
  }

  void showMessage(String message, {bool isError = true}) {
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

  bool _validate() {
    if (_controllerPassword.text.isEmpty ||
        _controllerNewPassword.text.isEmpty ||
        _controllerConfirmPassword.text.isEmpty) {
      showMessage("All fields are required");
      return false;
    }
    if (_controllerNewPassword.text.length < 6) {
      showMessage("New password must be at least 6 characters");
      return false;
    }
    if (_controllerNewPassword.text != _controllerConfirmPassword.text) {
      showMessage("Passwords do not match");
      return false;
    }
    return true;
  }

  Future<void> _changePassword() async {
    if (!_validate()) return;

    setState(() => isLoading = true);

    try {
      final response = await http.put(
        Uri.parse('${AppConfig.baseURL}/changePassword'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "emailDTO": _controllerEmail.text,
          "passwordDTO": _controllerPassword.text.trim(),
          "newPasswordDTO": _controllerNewPassword.text.trim(),
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        showMessage(data['Message'] ?? "Password changed", isError: false);
        _controllerPassword.clear();
        _controllerNewPassword.clear();
        _controllerConfirmPassword.clear();
        setState(() {
          obPassword = true;
          obNewPassword = true;
          obConfirmPassword = true;
        });
      } else {
        final data = jsonDecode(response.body);
        showMessage(data['Message'] ?? "Failed to change password");
      }
    } catch (e) {
      showMessage("Server error: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Widget _passwordField(
      TextEditingController controller,
      String label,
      bool obSecure,
      VoidCallback toggleVisibility,
      ) {
    return TextFormField(
      controller: controller,
      obscureText: obSecure,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
        suffixIcon: IconButton(
          icon: Icon(obSecure ? Icons.visibility_off : Icons.visibility),
          onPressed: toggleVisibility,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Change Password")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            TextFormField(
              controller: _controllerEmail,
              decoration: InputDecoration(
                labelText: "Email",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(5)),
              ),
              readOnly: true,
            ),
            const SizedBox(height: 10),
            _passwordField(
              _controllerPassword,
              "Current Password",
              obPassword,
                  () => setState(() => obPassword = !obPassword),
            ),
            const SizedBox(height: 10),
            _passwordField(
              _controllerNewPassword,
              "New Password",
              obNewPassword,
                  () => setState(() => obNewPassword = !obNewPassword),
            ),
            const SizedBox(height: 10),
            _passwordField(
              _controllerConfirmPassword,
              "Confirm Password",
              obConfirmPassword,
                  () => setState(() => obConfirmPassword = !obConfirmPassword),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: ElevatedButton(
            onPressed: isLoading ? null : _changePassword,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 45),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: isLoading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
                : const Text("Submit", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }
}