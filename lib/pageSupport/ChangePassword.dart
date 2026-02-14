import 'dart:convert';

import 'package:flutter/foundation.dart';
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

  final _focusEmail = FocusNode();
  final _focusPassword = FocusNode();
  final _focusNewPassword = FocusNode();
  final _focusConfirmPassword = FocusNode();

  bool obPassword = true;
  bool obNewPassword = true;
  bool obConfirmPassword = true;

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _controllerEmail.text = widget.email; // auto-fill email
  }

  @override
  void dispose() {
    _controllerEmail.dispose();
    _controllerPassword.dispose();
    _controllerNewPassword.dispose();
    _controllerConfirmPassword.dispose();

    _focusEmail.dispose();
    _focusPassword.dispose();
    _focusNewPassword.dispose();
    _focusConfirmPassword.dispose();
    super.dispose();
  }

  // Basic form validation
  bool _validate() {
    if (_controllerPassword.text.isEmpty ||
        _controllerNewPassword.text.isEmpty ||
        _controllerConfirmPassword.text.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("All fields are required")));
      return false;
    }
    if (_controllerNewPassword.text.length < 6) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("New password must be at least 6 characters")));
      return false;
    }
    if (_controllerNewPassword.text != _controllerConfirmPassword.text) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Passwords do not match")));
      return false;
    }
    return true;
  }

  // Example API call placeholder
  Future<void> _changePassword() async {
    if (!_validate()) return;

    setState(() {
      isLoading = true;
    });

    try {

      final response = await http.put(
        Uri.parse('${AppConfig.baseURL}/changePassword'),
        headers: {'Content-Type':'application/json'},
        body: jsonEncode({
          "emailDTO":_controllerEmail.text,
          "passwordDTO":_controllerPassword.text.trim(),
          "newPasswordDTO":_controllerNewPassword.text.trim()
        })
      );

      await Future.delayed(const Duration(seconds: 1)); // simulate API call

      if(response.statusCode==200){
        final Map<String,dynamic> data = await jsonDecode(response.body);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(data['Message'])));
        _controllerPassword.clear();
        _controllerNewPassword.clear();
        _controllerConfirmPassword.clear();
        setState(() {
          obPassword=true;
          obNewPassword=true;
          obConfirmPassword=true;
        });
      }
      else{
        final Map<String,dynamic> data = await jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['Message'])));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Widget _passwordField(TextEditingController controller, String label, bool obSecure,
      VoidCallback toggleVisibility, FocusNode focusNode) {
    return TextFormField(
      controller: controller,
      obscureText: obSecure,
      focusNode: focusNode,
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
              _focusPassword,
            ),
            const SizedBox(height: 10),
            _passwordField(
              _controllerNewPassword,
              "New Password",
              obNewPassword,
                  () => setState(() => obNewPassword = !obNewPassword),
              _focusNewPassword,
            ),
            const SizedBox(height: 10),
            _passwordField(
              _controllerConfirmPassword,
              "Confirm Password",
              obConfirmPassword,
                  () => setState(() => obConfirmPassword = !obConfirmPassword),
              _focusConfirmPassword,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Spacer(),
              ElevatedButton(
                onPressed: isLoading ? null : _changePassword,
                style: ButtonStyle(
                  textStyle: MaterialStateProperty.all(
                    const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  backgroundColor: MaterialStateProperty.resolveWith((states) {
                    if (states.contains(MaterialState.pressed)) return Colors.black12;
                    if (states.contains(MaterialState.disabled)) return Colors.blueGrey;
                    return Colors.blue;
                  }),
                  foregroundColor: MaterialStateProperty.all(Colors.white),
                ),
                child: isLoading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
                    : const Text("OK"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
