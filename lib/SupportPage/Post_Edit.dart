import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../appConfig.dart';
import 'privacy.dart';

class PostEdit extends StatefulWidget {
  final int postId;
  final String username;
  final Uint8List profile;
  final String textPost;
  final String imagePost; // base64 string
  final String privacy; // "Public" or "Private"

  const PostEdit({
    super.key,
    required this.username,
    required this.profile,
    required this.textPost,
    required this.imagePost,
    required this.privacy,
    required this.postId,
  });

  @override
  State<PostEdit> createState() => _PostEditState();
}

class _PostEditState extends State<PostEdit> {
  final TextEditingController _controllerContent = TextEditingController();
  final FocusNode _focusContent = FocusNode();

  bool valuePrivacy = true;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _controllerContent.text = widget.textPost;
    valuePrivacy = widget.privacy == "Public";
  }

  // ================= SHOW MESSAGE =================
  void showMessage(String message, {Color bgColor = Colors.black87}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: bgColor,
      ),
    );
  }

  // ================= PRIVACY =================
  Future<void> finalPrivacy(BuildContext context) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => Privacy(value: valuePrivacy)),
    );

    if (result != null) {
      setState(() {
        valuePrivacy = result;
      });
    }
  }

  // ================= UPDATE POST =================
  Future<void> UpdatePost() async {
    final privacyString = valuePrivacy ? "Public" : "Private";

    setState(() => isLoading = true);
    _focusContent.unfocus();

    try {
      var request = http.MultipartRequest(
        "PUT",
        Uri.parse("${AppConfig.baseURL}/editPost"),
      );

      request.fields["postId_DTO"] = widget.postId.toString();
      request.fields["textPost_DTO"] = _controllerContent.text.trim();
      request.fields["privacy_DTO"] = privacyString;

      final response = await request.send();
      final body = await response.stream.bytesToString();

      if (!mounted) return;

      if (response.statusCode == 200) {
        showMessage("Post updated successfully", bgColor: Colors.green);
        Navigator.pop(context, true);
      } else {
        showMessage("Update failed: $body", bgColor: Colors.red);
      }
    } catch (e) {
      showMessage("Error: $e", bgColor: Colors.red);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Post")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// PROFILE HEADER
            Container(
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xffD5E0E6)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () => print('Go to profile'),
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    CircleAvatar(
                      radius: 20,
                      backgroundImage: MemoryImage(widget.profile),
                    ),
                    const SizedBox(width: 15),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.username,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          "Suggested for you",
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 15),

            /// TEXT
            TextFormField(
              controller: _controllerContent,
              maxLines: 5,
              focusNode: _focusContent,
              decoration: InputDecoration(
                hintText: "What's on your mind?",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            const SizedBox(height: 15),

            /// IMAGE PREVIEW
            if (widget.imagePost.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  base64Decode(widget.imagePost),
                  height: 360,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
          ],
        ),
      ),

      /// BOTTOM BAR
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          child: Row(
            children: [
              /// PRIVACY BUTTON
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                    side: const BorderSide(color: Colors.black, width: 1),
                  ),
                ),
                onPressed: () => finalPrivacy(context),
                child: Row(
                  children: [
                    Text(valuePrivacy ? "Public" : "Private"),
                    const SizedBox(width: 5),
                    Icon(valuePrivacy ? Icons.public : Icons.lock, size: 18),
                  ],
                ),
              ),

              const Spacer(),

              /// POST BUTTON
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: isLoading ? null : UpdatePost,
                child: isLoading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                    : const Text("Update"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}