import 'package:flutter/material.dart';
import 'ChangePassword.dart';

class Setting extends StatefulWidget {
  final String email;
  const Setting({super.key, required this.email});

  @override
  State<Setting> createState() => _SettingState();
}

class _SettingState extends State<Setting> {
  int selectIndex = -1; // -1 = none selected

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Setting")),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ListButton(
              title: "Change Password",
              select: selectIndex == 1,
              onTap: () async {
                setState(() {
                  selectIndex = 1;
                });
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PasswordChange(email:widget.email),
                  ),
                );
                setState(() {
                  selectIndex = -1;
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Updated ListButton with tap callback and highlight
class _ListButton extends StatelessWidget {
  final String title;
  final bool select;
  final VoidCallback onTap;

  const _ListButton({
    super.key,
    required this.title,
    required this.select,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
      decoration: BoxDecoration(
        color: select ? Colors.blue.shade100 : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: ListTile(title: Text(title)),
        ),
      ),
    );
  }
}
