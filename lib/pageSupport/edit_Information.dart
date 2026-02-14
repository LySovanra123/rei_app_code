import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:learn9/pageMain/Account.dart';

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
  final _focusNodeBio = FocusNode();

  final _controllerDateOfBirth = TextEditingController();
  final _focusNodeDOB = FocusNode();

  final GlobalKey<AccountPageState> _accountKey = GlobalKey<AccountPageState>();

  String? _gender;
  String? _isSelectCity;

  final String baseUrl = kIsWeb
      ? 'http://localhost:8080/api'
      : 'http://192.168.100.45:8080/api';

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

    // make sure gender matches radio values
    _gender = widget.gender.toLowerCase(); // "male" or "female"

    _isSelectCity = widget.address;

    // format DateTime => yyyy-MM-dd
    final dob = widget.dateOfBirth;
    _controllerDateOfBirth.text =
        "${dob.year}-${dob.month.toString().padLeft(2, '0')}-${dob.day.toString().padLeft(2, '0')}";
  }

  @override
  void dispose() {
    _controllerBio.dispose();
    _focusNodeBio.dispose();
    _controllerDateOfBirth.dispose();
    _focusNodeDOB.dispose();
    super.dispose();
  }

  Future<void> updateInformation() async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/updateInformation'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "emailDTO": widget.email,
          "bioDTO": _controllerBio.text.trim(),
          "genderDTO": _gender,
          "addressDTO": _isSelectCity,
          "dateOfBirthDTO": _controllerDateOfBirth.text,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Updated successfully!")));

        // Close screen and return 'true' to indicate update
        Navigator.pop(context, true);
      } else {
        final data = jsonDecode(response.body);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(data['message'])));
      }
    } catch (e) {
      debugPrint("Error updateInformation: $e");
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Information")),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Bio
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffDDE8ED),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Bio",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    TextFormField(
                      controller: _controllerBio,
                      maxLines: 5,
                      focusNode: _focusNodeBio,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              /// Gender
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffD1E0E8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Gender",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    RadioListTile<String>(
                      title: const Text("Male"),
                      value: "male",
                      groupValue: _gender,
                      onChanged: (value) {
                        setState(() {
                          _gender = value;
                        });
                      },
                    ),
                    RadioListTile<String>(
                      title: const Text("Female"),
                      value: "female",
                      groupValue: _gender,
                      onChanged: (value) {
                        setState(() {
                          _gender = value;
                        });
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              /// Date of Birth
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffADC9D9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Date of Birth",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    TextFormField(
                      controller: _controllerDateOfBirth,
                      focusNode: _focusNodeDOB,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: "yyyy-MM-dd",
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      onTap: () async {
                        final DateTime? pickedDate = await showDatePicker(
                          context: context,
                          initialDate: widget.dateOfBirth,
                          firstDate: DateTime(1900),
                          lastDate: DateTime.now(),
                        );

                        if (pickedDate != null) {
                          setState(() {
                            _controllerDateOfBirth.text =
                                "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              ///Address
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xff91B5CC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Address",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    DropdownButton<String>(
                      value: _isSelectCity,
                      hint: const Text("Select City"),
                      items: _cities
                          .map(
                            (city) => DropdownMenuItem<String>(
                              value: city,
                              child: Text(city),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _isSelectCity = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              ///Button Accept
              ElevatedButton(
                onPressed: () {
                  updateInformation();
                },
                style: ButtonStyle(
                  // Background color
                  backgroundColor: MaterialStateProperty.all(
                    const Color(0xff28ABF7),
                  ),

                  // Text color
                  foregroundColor: MaterialStateProperty.all(Colors.white),

                  // Text style
                  textStyle: MaterialStateProperty.all(
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  // Button shape (rounded corners)
                  shape: MaterialStateProperty.all(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),

                  // Fixed size
                  fixedSize: MaterialStateProperty.all(
                    const Size(double.infinity, 50),
                  ),
                ),
                child: const Text("Edit"),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
