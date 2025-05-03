// lib/main.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pages/landing_page.dart';
import 'pages/login_page.dart';
import 'pages/signup_page.dart';
import 'pages/home_page.dart';
import 'pages/search_page.dart';
import 'pages/add_event.dart';
import 'pages/calendar_page.dart';
import 'pages/profile_page.dart';
import 'widgets/navbar.dart';

void main() {
  runApp(const MyApp());
}
// I HATE MY LIFE 🥰
class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeConnect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      initialRoute: '/',
      routes: {
        '/': (c) => const LandingPage(),
        '/login': (c) => const LoginPage(),
        '/signup': (c) => const SignUpPage(),
        '/main': (c) => const MainScreen(),
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  late Future<bool> _isOrgFuture;

  final List<Widget> _pages = const [
    HomePage(),
    SearchPage(),
    AddEventPage(),
    CalendarPage(),
    ProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    _isOrgFuture = _loadIsOrganization();
  }

  Future<bool> _loadIsOrganization() async {
    final prefs = await SharedPreferences.getInstance();
    final type = prefs.getString('userType') ?? 'personal';
    return type == 'organization';
  }

  void _onTabTapped(int index, bool isOrg) {
    // Kalau personal dan tab AddEvent (index 2), blok
    if (!isOrg && index == 2) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isOrgFuture,
      builder: (ctx, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final isOrg = snap.data ?? false;
        return Scaffold(
          body: SafeArea(child: _pages[_currentIndex]),
          bottomNavigationBar: AppNavBar(
            currentIndex: _currentIndex,
            onTap: (i) => _onTabTapped(i, isOrg),
            isOrganization: isOrg,
          ),
        );
      },
    );
  }
}
