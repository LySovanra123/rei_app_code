import 'dart:typed_data';

import 'package:flutter/material.dart';

class FullImage extends StatelessWidget {
  final Uint8List imageBytes;

  const FullImage({super.key, required this.imageBytes});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
      ),
      body: Center(child: Image.memory(imageBytes, fit: BoxFit.contain)),
    );
  }
}
