import 'package:flutter/material.dart';

class AppNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool isOrganization;

  const AppNavBar({
    Key? key,
    required this.currentIndex,
    required this.onTap,
    required this.isOrganization,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Build the list of items, omitting AddEvent for non‑organization users
    final items = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
        icon: Icon(Icons.home),
        label: '',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.search),
        label: '',
      ),
      if (isOrganization)
        const BottomNavigationBarItem(
          icon: Icon(Icons.add_box),
          label: '',
        ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.calendar_today),
        label: '',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.account_circle),
        label: '',
      ),
    ];

    // Compute the index into `items` from the "page index" (currentIndex)
    int effectiveIndex = currentIndex;
    if (!isOrganization && effectiveIndex >= 3) {
      // shift down by one for calendar & profile
      effectiveIndex -= 1;
    }

    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: effectiveIndex,
      onTap: (i) {
        // map tapped item back to page index
        int targetIndex = i;
        if (!isOrganization && i >= 2) {
          // for personal: items[2] is calendar → page index 3
          targetIndex = i + 1;
        }
        onTap(targetIndex);
      },
      items: items,
    );
  }
}
