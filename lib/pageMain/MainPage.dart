import 'dart:typed_data';
import 'package:flutter/material.dart';

import 'Account.dart';
import 'Friend.dart';
import 'Home.dart';
import 'Post.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final PageController _pageController = PageController();
  int selectDevice = 0;
  int _selectedIndex = 0;
  final GlobalKey<HomePageState> _homeKey = GlobalKey<HomePageState>();
  final GlobalKey<FriendPageState> _friendKey = GlobalKey<FriendPageState>();
  final GlobalKey<AccountPageState> _accountKey = GlobalKey<AccountPageState>();

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;

    final email = args['email'];
    final fullName = args['fullName'];
    final Uint8List? profile = args['profile'];

    final List<Widget> _pages = [
      HomePage(key: _homeKey, email: email, fullName: fullName),
      PostPage(email: email, fullName: fullName, profile: profile),
      FriendPage(key: _friendKey, email: email),
      AccountPage(key: _accountKey, email: email, fullName: fullName,profile: profile),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Text(
              "Rei",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 25,
                color: Colors.black,
              ),
            ),
            Text(
              "App",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 25,
                color: Colors.blue,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: IconButton(
              onPressed: () {},
              icon: Icon(
                Icons.messenger_outline_outlined,
                color: Colors.blue,
                size: 30,
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        height: 70,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() {
            _selectedIndex = index;
          });
          _homeKey.currentState?.getDataPost();
          _friendKey.currentState?.fetchFriends();
          _accountKey.currentState?.getYourPost();
          _accountKey.currentState?.getCountPost();
          _accountKey.currentState?.getCountFriend();
        },
        backgroundColor: Colors.white, // bar background
        indicatorColor: Colors.transparent, // remove selection background
        destinations: [
          NavigationDestination(
            icon: Image.asset(
              "assets/Image/icon_png/home.png",
              width: 20,
              height: 20,
            ),
            selectedIcon: Image.asset(
              "assets/Image/icon_png/home (1).png",
              width: 20,
              height: 20,
            ),
            label: "",
          ),
          NavigationDestination(
            icon: Image.asset(
              "assets/Image/icon_png/more.png",
              width: 20,
              height: 20,
            ),
            selectedIcon: Image.asset(
              "assets/Image/icon_png/addition.png",
              width: 20,
              height: 20,
            ),
            label: "",
          ),
          NavigationDestination(
            icon: Image.asset(
              "assets/Image/icon_png/group.png",
              width: 20,
              height: 20,
            ),
            selectedIcon: Image.asset(
              "assets/Image/icon_png/group (1).png",
              width: 20,
              height: 20,
            ),
            label: "",
          ),
          NavigationDestination(
            icon: CircleAvatar(
              radius: 12,
              backgroundImage: profile != null ? MemoryImage(profile) : null,
              child: profile == null
                  ? const Icon(Icons.person, size: 16)
                  : null,
            ),
            selectedIcon: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.blue, width: 2),
              ),
              child: CircleAvatar(
                radius: 12,
                backgroundImage: profile != null ? MemoryImage(profile) : null,
                child: profile == null
                    ? const Icon(Icons.person, size: 16)
                    : null,
              ),
            ),
            label: '',
          ),
        ],
      ),
    );
  }
}
