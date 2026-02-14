import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Size;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../Model/menuPost.dart';
import '../appConfig.dart';
import '../pageSupport/privacy.dart';
import 'Account.dart';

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

  XFile? imageFile;
  String? imageBase64;

  //default privacy
  bool valuePrivacy = true;

  int defaultLike = 0;


  Future<void> finalPrivacy(BuildContext context) async {
    try {
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (context) => Privacy(value: valuePrivacy)),
      );

      if (result != null) {
        setState(() {
          valuePrivacy = result!;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error Privacy")));
    }
  }

  /// Pick image
  Future<void> pickImage() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        imageFile = image;
        imageBase64 = base64Encode(bytes);
      });
    }
  }

  /// Post data to Spring Boot
  Future<void> postData() async {
    final now = DateTime.now();
    final formatTime =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';

    String privacyString = valuePrivacy ? "Public" : "Private";

    var request = http.MultipartRequest("POST", Uri.parse("${AppConfig.baseURL}/postData"));

    request.fields["emailPost_DTO"] = widget.email!;
    request.fields["textPost_DTO"] = _controllerContent.text;
    request.fields["privacy_DTO"] = privacyString!;
    request.fields['like_DTO'] = defaultLike.toString();
    request.fields["dateOfPost_DTO"] = formatTime;

    if (imageFile != null) {
      final bytes = await imageFile!.readAsBytes();

      request.files.add(
        http.MultipartFile.fromBytes(
          "imagePost_DTO",
          bytes,
          filename: imageFile!.name, // important
        ),
      );
    }

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode == 200 || response.statusCode == 201) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Post successful")));

      _controllerContent.clear();
      setState(() {
        valuePrivacy=true;
        imageFile = null;
        imageBase64 = null;
      });
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Post failed: $body")));
    }
  }

  @override
  void dispose() {
    _controllerContent.dispose();
    _focusContent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),

            /// Profile header
            Container(
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xffD5E0E6)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () {
                  print('Go to profile');
                },
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    CircleAvatar(
                      radius: 20,
                      backgroundImage: widget.profile != null
                          ? MemoryImage(widget.profile!)
                          : null,
                    ),
                    const SizedBox(width: 15),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.fullName ?? '',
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
                    const Spacer(),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.more_horiz),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 15),

            /// Post content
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

            /// Selected Image Preview
            if (imageFile != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  base64Decode(imageBase64!),
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),

            const SizedBox(height: 15),

            /// Media menu
            SizedBox(
              height: 150,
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
                          pickImage();
                        }
                      },
                      child: Container(
                        width: 120,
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

      /// Bottom bar
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              // "Public" button: height fixed, width auto
              ElevatedButton(
                style: ButtonStyle(
                  minimumSize: MaterialStateProperty.all(
                    Size(0, 30), // width 0 = auto, height = 25
                  ),
                  padding: MaterialStateProperty.all(
                    EdgeInsets.symmetric(horizontal: 12), // horizontal spacing
                  ),
                  backgroundColor: MaterialStateProperty.all(Colors.white),
                  shape: MaterialStateProperty.all(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                      side: BorderSide(
                        color: Colors.black, // border color
                        width: 1, // border width
                      ),
                    ),
                  ),
                  foregroundColor: MaterialStateProperty.all(Colors.black),
                ),
                onPressed: () {
                  finalPrivacy(context);
                },
                child: Row(
                  children: [
                    Text(valuePrivacy ? "Public" : "Private"),
                    const SizedBox(width: 5),
                    Icon(valuePrivacy ? Icons.public : Icons.lock, size: 18),
                  ],
                ),
              ),

              const Spacer(), // pushes the next button to the right
              // "Post" button: default styling, can expand if you want
              ElevatedButton(
                style: ButtonStyle(
                  textStyle: MaterialStateProperty.all(
                    TextStyle(fontWeight: FontWeight.w700),
                  ),
                  padding: MaterialStateProperty.all(
                    EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  shape: MaterialStateProperty.all(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: Colors.black, // border color
                        width: 1, // border width
                      ),
                    ),
                  ),
                  foregroundColor: MaterialStateProperty.all(Colors.black),
                ),
                onPressed: () {
                  postData();
                },
                child: Text("Post", style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
