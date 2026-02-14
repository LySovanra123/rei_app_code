import 'package:flutter/material.dart';

class Privacy extends StatefulWidget {
  final bool value;
  const Privacy({super.key, required this.value});

  @override
  State<Privacy> createState() => _PrivacyState();
}

class _PrivacyState extends State<Privacy> {
  late bool selector; // true = Public, false = Private

  @override
  void initState() {
    super.initState();
    selector = widget.value;
  }

  void _setPrivacy(bool value) {
    setState(() {
      selector = value;
    });
  }

  void _done() {
    // Return selected privacy to previous page
    Navigator.pop(context, selector);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Privacy")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Who can see your post?",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            const Text(
              "Your post will show up in feed, on your profile and in search result.\n"
                  "Your default audience is set to Public, but you can change the audience of this specific post.",
            ),
            const SizedBox(height: 20),

            // Public option
            _TabListPrivacy(
              title: "Public",
              icon: const Icon(Icons.public),
              subtitle: "Anyone on or off ReiApp",
              selector: selector, // true = selected
              onChanged: (val) => _setPrivacy(true),
            ),
            const SizedBox(height: 10),

            // Private option
            _TabListPrivacy(
              title: "Private",
              icon: const Icon(Icons.lock),
              subtitle: "Only you can see this post",
              selector: !selector, // false = selected
              onChanged: (val) => _setPrivacy(false),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              const Spacer(),
              ElevatedButton(
                style: ButtonStyle(
                  backgroundColor:
                  MaterialStateProperty.resolveWith<Color>((states) {
                    if (states.contains(MaterialState.pressed)) {
                      return Colors.black;
                    }
                    return Colors.blue;
                  }),
                  foregroundColor: MaterialStateProperty.all(Colors.white),
                ),
                onPressed: _done,
                child: const Text("Done"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabListPrivacy extends StatelessWidget {
  final bool selector;
  final Function(bool) onChanged;
  final String title;
  final String subtitle;
  final Icon icon;

  const _TabListPrivacy({
    super.key,
    required this.subtitle,
    required this.title,
    required this.selector,
    required this.onChanged,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: () => onChanged(!selector),
        child: ListTile(
          leading: Checkbox(
            shape: const CircleBorder(),
            value: selector,
            onChanged: (val) => onChanged(val!),
          ),
          title: Row(
            children: [
              icon,
              const SizedBox(width: 8),
              Text(title),
            ],
          ),
          subtitle: Text(subtitle),
        ),
      ),
    );
  }
}
