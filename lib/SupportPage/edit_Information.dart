import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:rei_app/appConfig.dart';

class EditInformation extends StatefulWidget {
  final String bio;
  final String gender;
  final String address;
  final DateTime dateOfBirth;
  final String email;

  const EditInformation({
    super.key,
    required this.bio,
    required this.gender,
    required this.address,
    required this.dateOfBirth,
    required this.email,
  });

  @override
  State<EditInformation> createState() => _EditInformationState();
}

class _EditInformationState extends State<EditInformation> {
  final _controllerBio = TextEditingController();
  final _controllerDateOfBirth = TextEditingController();

  String? _gender;
  String? _selectedCity;
  bool isLoading = false;

  final List<String> _cities = [
    "Phnom Penh",
    "Siem Reap",
    "Sihanoukville",
    "Battambang",
    "Kampong Cham",
    "Kampong Speu",
    "Kampong Thom",
    "Kandal",
    "Takeo",
    "Prey Veng",
    "Svay Rieng",
    "Banteay Meanchey",
    "Koh Kong",
    "Pailin",
    "Oddar Meanchey",
    "Mondulkiri",
    "Ratanakiri",
    "Stung Treng",
    "Kep",
  ];

  @override
  void initState() {
    super.initState();
    _controllerBio.text = widget.bio;
    _gender = widget.gender.toLowerCase();
    _selectedCity = widget.address;
    final dob = widget.dateOfBirth;
    _controllerDateOfBirth.text =
    "${dob.year}-${dob.month.toString().padLeft(2, '0')}-${dob.day.toString().padLeft(2, '0')}";
  }

  @override
  void dispose() {
    _controllerBio.dispose();
    _controllerDateOfBirth.dispose();
    super.dispose();
  }

  void showMessage(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> updateInformation() async {
    if (_controllerBio.text.isEmpty) {
      showMessage("Bio cannot be empty");
      return;
    }
    if (_gender == null) {
      showMessage("Please select a gender");
      return;
    }
    if (_selectedCity == null) {
      showMessage("Please select a city");
      return;
    }
    if (_controllerDateOfBirth.text.isEmpty) {
      showMessage("Please select a date of birth");
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.put(
        Uri.parse('${AppConfig.baseURL}/updateInformation'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "emailDTO": widget.email,
          "bioDTO": _controllerBio.text.trim(),
          "genderDTO": _gender,
          "addressDTO": _selectedCity,
          "dateOfBirthDTO": _controllerDateOfBirth.text,
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        showMessage("Updated successfully!", isError: false);
        Navigator.pop(context, true);
      } else {
        final data = jsonDecode(response.body);
        showMessage(data['message'] ?? "Failed to update information");
      }
    } catch (e) {
      debugPrint("Error updateInformation: $e");
      showMessage("Error: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: widget.dateOfBirth,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _controllerDateOfBirth.text =
        "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Information")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bio
            Text("Bio", style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            TextFormField(
              controller: _controllerBio,
              maxLines: 5,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 15),

            // Gender
            Text("Gender", style: const TextStyle(fontWeight: FontWeight.bold)),
            RadioListTile<String>(
              title: const Text("Male"),
              value: "male",
              groupValue: _gender,
              onChanged: (v) => setState(() => _gender = v),
            ),
            RadioListTile<String>(
              title: const Text("Female"),
              value: "female",
              groupValue: _gender,
              onChanged: (v) => setState(() => _gender = v),
            ),
            const SizedBox(height: 15),

            // Date of Birth
            Text("Date of Birth", style: const TextStyle(fontWeight: FontWeight.bold)),
            TextFormField(
              controller: _controllerDateOfBirth,
              readOnly: true,
              decoration: const InputDecoration(
                suffixIcon: Icon(Icons.calendar_today),
              ),
              onTap: _pickDate,
            ),
            const SizedBox(height: 15),

            // Address
            Text("Address", style: const TextStyle(fontWeight: FontWeight.bold)),
            DropdownButtonFormField<String>(
              value: _selectedCity,
              items: _cities
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedCity = v),
              decoration: InputDecoration(
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 20),

            // Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : updateInformation,
                child: isLoading
                    ? const CircularProgressIndicator(
                  color: Colors.white,
                )
                    : const Text("Save", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}