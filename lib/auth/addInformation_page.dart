import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../appConfig.dart';

class AddInformationPage extends StatelessWidget {
  const AddInformationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final emailArg = ModalRoute.of(context)?.settings.arguments;
    final email = emailArg is String ? emailArg : '';
    return PageAddInformation(email: email);
  }
}

class PageAddInformation extends StatefulWidget {
  final String email;
  const PageAddInformation({super.key, required this.email});

  @override
  State<PageAddInformation> createState() => _PageAddInformationState();
}

class _PageAddInformationState extends State<PageAddInformation> {
  final TextEditingController _bioController = TextEditingController();

  bool isLoading = false;

  String? _gender;
  String? _selectedCity;
  DateTime? _dob;
  XFile? imageFile;
  Uint8List? webImageBytes; // for web
  final _focusBio = FocusNode();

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

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1970),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _dob = picked;
        _focusBio.unfocus();
      });
    }
  }

  String get _dobText {
    if (_dob == null) return "Not selected";
    return "${_dob!.year}-${_dob!.month.toString().padLeft(2, '0')}-${_dob!.day.toString().padLeft(2, '0')}";
  }

  //pick image
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
      maxWidth: 800,
    );

    if (image != null) {
      if (kIsWeb) {
        webImageBytes = await image.readAsBytes();
      }

      setState(() {
        imageFile = image;
      });
    }
  }

  //Convert image to String base64
  Future<String> imageToBase64(XFile image) async {
    final bytes = await image.readAsBytes();
    return base64Encode(bytes);
  }

  //add information function
  Future<void> _accept() async {
    setState(() => isLoading = true);
    try {
      final response = await http.put(
        Uri.parse('${AppConfig.baseURL}/addInformation'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "emailDTO": widget.email,
          "profileDTO": await imageToBase64(imageFile!),
          "genderDTO": _gender,
          "dateOfBirthDTO": _dobText,
          "addressDTO": _selectedCity,
          "bioDTO": _bioController.text.trim(),
        }),
      );

      if (response.statusCode == 200) {
        final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};

        final emailArg = data['emailDTO'] ?? widget.email;
        final fullName = data['usernameDTO'] ?? '';
        Uint8List? imageBytes;

        if (data['profileDTO'] != null &&
            data['profileDTO'].toString().isNotEmpty) {
          try {
            imageBytes = base64Decode(data['profileDTO']);
          } catch (e) {
            debugPrint("Failed to decode image: $e");
          }
        }

        final bioArg = data['bioDTO'] ?? '';
        final dateOfBirth = data['dateOfBirthDTO'] ?? '';
        final address = data['addressDTO'] ?? '';

        // Pass all data as a Map to the home page
        Navigator.pushReplacementNamed(
          context,
          '/home',
          arguments: {
            'email': emailArg,
            'fullName': fullName,
            'profile': imageBytes,
            'bio': bioArg,
            'dob': dateOfBirth,
            'address': address,
          },
        );
      } else {
        print("Error:${response.statusCode}");
        final msg = jsonDecode(response.body)['Message'] ?? 'Unknown error';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: Server')));
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Add your information",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Text(
              "Create your profile",
              style: const TextStyle(fontWeight: FontWeight.w300, fontSize: 18),
            ),

            /// Profile image
            const SizedBox(height: 10),
            Material(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: _pickImage,
                child: SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: Center(
                    child: CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.grey,
                      backgroundImage: imageFile != null
                          ? (kIsWeb
                                ? MemoryImage(webImageBytes!)
                                : FileImage(File(imageFile!.path))
                                      as ImageProvider)
                          : null,
                      child: imageFile == null
                          ? const Icon(
                              Icons.person,
                              size: 80,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 15),

            /// Bio
            const Text(
              "Bio",
              style: TextStyle(fontWeight: FontWeight.w300, fontSize: 18),
            ),
            const SizedBox(height: 5),
            TextFormField(
              controller: _bioController,
              maxLines: 5,
              focusNode: _focusBio,
              decoration: InputDecoration(
                hintText: "Write something about yourself.",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            const SizedBox(height: 15),

            /// Gender
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Gender",
                    style: TextStyle(fontWeight: FontWeight.w300, fontSize: 18),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text("Male"),
                          value: "male",
                          groupValue: _gender,
                          onChanged: (value) {
                            setState(() => _gender = value);
                            _focusBio.unfocus();
                          },
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text("Female"),
                          value: "female",
                          groupValue: _gender,
                          onChanged: (value) {
                            setState(() => _gender = value);
                            _focusBio.unfocus();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            /// Date of Birth
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Date of Birth",
                    style: TextStyle(fontWeight: FontWeight.w300, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: _pickDate,
                        child: const Text("Select Date"),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Container(
                          height: 40,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            border: Border.all(),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(_dobText),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            /// Address
            const Text(
              "Address",
              style: TextStyle(fontWeight: FontWeight.w300, fontSize: 18),
            ),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(15),
              ),
              child: DropdownButton<String>(
                value: _selectedCity,
                hint: const Text("Select your city"),
                isExpanded: true,
                underline: const SizedBox(),
                items: _cities
                    .map(
                      (city) =>
                          DropdownMenuItem(value: city, child: Text(city)),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() => _selectedCity = value);
                },
              ),
            ),

            const SizedBox(height: 30),

            /// Accept Button
            ElevatedButton(
              style: ButtonStyle(
                minimumSize: MaterialStateProperty.all(
                  const Size(double.infinity, 45),
                ),
                backgroundColor: MaterialStateProperty.all(Colors.blue),
                foregroundColor: MaterialStateProperty.all(Colors.white),
              ),
              onPressed: isLoading ? null : _accept,
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      "Accept",
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
