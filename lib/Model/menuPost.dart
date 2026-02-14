class MenuPost {
  final String textIcon;
  final String primaryIcon;  // can be .ico
  final String fallbackIcon; // must be .png

  MenuPost({
    required this.textIcon,
    required this.primaryIcon,
    required this.fallbackIcon,
  });

  static final List<MenuPost> listMenuPost = [
    MenuPost(
      textIcon: 'Add Image',
      primaryIcon: 'assets/Image/icons/image.ico',
      fallbackIcon: 'assets/Image/icon_png/image.png',
    ),
  ];
}
