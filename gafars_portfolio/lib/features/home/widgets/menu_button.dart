import 'package:flutter/material.dart';

class MenuButton extends StatelessWidget {
  const MenuButton({super.key});

  @override
  Widget build(BuildContext context) => Builder(
    builder: (scaffoldContext) => IconButton(
      tooltip: 'Open navigation',
      icon: const Icon(Icons.menu_rounded),
      onPressed: () => Scaffold.of(scaffoldContext).openDrawer(),
    ),
  );
}
