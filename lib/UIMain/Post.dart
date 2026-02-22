import 'dart:typed_data';
import 'package:flutter/material.dart' hide Size;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../Model/menuPost.dart';
import '../SupportPage/privacy.dart';
import '../appConfig.dart';

class PostPage extends StatefulWidget {
  final String? email;
  final String? fullName;
  final Uint8List? profile;

  const PostPage({
    super.key,
    required this.email,
    required this.fullName,
    required this.profile,
  });

  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  final TextEditingController _controllerContent = TextEditingController();
  final FocusNode _focusContent = FocusNode();

  XFile? _imageFile;
  Uint8List? _imageBytes;
  bool _isLoading = false;
  bool _isPublic = true;

  // ===============================
  // Reusable Snackbar
  // ===============================
  void _showMessage(String message, {Color color = Colors.red}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ===============================
  // Privacy Page
  // ===============================
  Future<void> _openPrivacyPage() async {
    try {
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) => Privacy(value: _isPublic),
        ),
      );

      if (result != null && mounted) {
        setState(() => _isPublic = result);
      }
    } catch (_) {
      _showMessage("Privacy selection failed");
    }
  }

  // ===============================
  // Pick Image
  // ===============================
  Future<void> _pickImage() async {
    final picker = ImagePicker();

    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null) {
      final bytes = await image.readAsBytes();

      if (mounted) {
        setState(() {
          _imageFile = image;
          _imageBytes = bytes; // store bytes
        });
      }
    }
  }

  // ===============================
  // Post Data
  // ===============================
  Future<void> _postData() async {
    if (_controllerContent.text.trim().isEmpty &&
        _imageFile == null) {
      _showMessage("Post cannot be empty");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final now = DateTime.now();
      final formattedDate =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} "
          "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";

      final request = http.MultipartRequest(
        "POST",
        Uri.parse("${AppConfig.baseURL}/postData"),
      );

      request.fields["emailPost_DTO"] = widget.email ?? "";
      request.fields["textPost_DTO"] = _controllerContent.text.trim();
      request.fields["privacy_DTO"] = _isPublic ? "Public" : "Private";
      request.fields["like_DTO"] = "0";
      request.fields["dateOfPost_DTO"] = formattedDate;

      if (_imageFile != null) {
        final bytes = await _imageFile!.readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            "imagePost_DTO",
            bytes,
            filename: _imageFile!.name,
          ),
        );
      }

      final response = await request.send();
      final body = await response.stream.bytesToString();

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        _showMessage("Post successful", color: Colors.green);

        _controllerContent.clear();

        if (mounted) {
          setState(() {
            setState(() {
              _imageFile = null;
              _imageBytes = null;
              _isPublic = true;
            });
          });
        }
      } else {
        _showMessage("Post failed");
      }
    } catch (e) {
      _showMessage("Connection error");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _controllerContent.dispose();
    _focusContent.dispose();
    super.dispose();
  }

  // ===============================
  // UI
  // ===============================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),

            // ===============================
            // Profile Header
            // ===============================
            Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xffD5E0E6)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: widget.profile != null
                        ? MemoryImage(widget.profile!)
                        : null,
                    child: widget.profile == null
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Text(
                      widget.fullName ?? "",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            // ===============================
            // Content Field
            // ===============================
            TextFormField(
              controller: _controllerContent,
              focusNode: _focusContent,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: "What's on your mind?",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            const SizedBox(height: 15),


            // ===============================
            // Image Preview (Cross Platform)
            // ===============================
            if (_imageBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _imageBytes!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),

            const SizedBox(height: 15),

            // ===============================
            // Menu
            // ===============================
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: MenuPost.listMenuPost.length,
                itemBuilder: (context, index) {
                  final item = MenuPost.listMenuPost[index];

                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: InkWell(
                      onTap: () {
                        if (item.textIcon == "Add Image") {
                          _pickImage();
                        }
                      },
                      child: Container(
                        width: 110,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: Colors.black),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              item.primaryIcon ?? item.fallbackIcon!,
                              height: 50,
                              errorBuilder: (context, error, stackTrace) {
                                return Image.asset(
                                  item.fallbackIcon ??
                                      'assets/Image/icon_png/default.png',
                                  height: 50,
                                );
                              },
                            ),
                            Text(item.textIcon ?? ''),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),

      // ===============================
      // Bottom Bar
      // ===============================
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              ElevatedButton(
                onPressed: _openPrivacyPage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Colors.black),
                ),
                child: Row(
                  children: [
                    Text(_isPublic ? "Public" : "Private"),
                    const SizedBox(width: 5),
                    Icon(
                      _isPublic ? Icons.public : Icons.lock,
                      size: 18,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: _isLoading ? null : _postData,
                child: _isLoading
                    ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text(
                  "Post",
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}