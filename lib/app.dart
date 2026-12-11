import 'package:flutter/material.dart';

import 'data/youtube_api.dart';
import 'screens/create_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/search_screen.dart';
import 'screens/shorts_screen.dart';
import 'screens/subscriptions_screen.dart';
import 'theme.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _index = 0;
  late final ApiClient _apiClient = ApiClient();

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SearchScreen(apiClient: _apiClient),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onOpenSearch: _openSearch, dataSource: _apiClient),
          ShortsScreen(apiClient: _apiClient),
          const CreateScreen(),
          const SubscriptionsScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: Color(0xFF15263B), width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _index,
          onTap: (index) {
            setState(() {
              _index = index;
            });
          },
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_outlined),
              activeIcon: const Icon(Icons.home),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.bolt_outlined),
              activeIcon: const Icon(Icons.bolt),
              label: 'Shorts',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.add),
              activeIcon: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.add,
                  color: ViseTubeTheme.background,
                  size: 18,
                ),
              ),
              label: 'Buat',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.subscriptions_outlined),
              activeIcon: const Icon(Icons.subscriptions),
              label: 'Subscription',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.account_circle_outlined),
              activeIcon: const Icon(Icons.account_circle),
              label: 'Anda',
            ),
          ],
        ),
      ),
    );
  }
}
