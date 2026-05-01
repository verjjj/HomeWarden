import 'package:flutter/material.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.currentIndex});

  final int currentIndex;

  void _onTap(BuildContext context, int index) {
    if (index == currentIndex) return;

    final routes = <int, String>{
      0: '/dashboard',
      1: '/resources',
      2: '/subscriptions',
      3: '/operations',
    };

    final route = routes[index];
    if (route != null) {
      Navigator.pushReplacementNamed(context, route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: (index) => _onTap(context, index),
      type: BottomNavigationBarType.fixed,
      selectedItemColor: const Color(0xFF6366F1),
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Главная'),
        BottomNavigationBarItem(icon: Icon(Icons.inventory), label: 'Ресурсы'),
        BottomNavigationBarItem(icon: Icon(Icons.subscriptions), label: 'Подписки'),
        BottomNavigationBarItem(icon: Icon(Icons.compare_arrows), label: 'Операции'),
      ],
    );
  }
}
