import 'package:flutter/material.dart';
import '../../utils/performance_monitor.dart';
import '../../utils/app_disposal_manager.dart';
import '../chat/chat_list_screen.dart';
import '../setting/setting_screens.dart';
import '../../widgets/common/app_drawer.dart';
import '../events/artist/enhanced_events_screen.dart';
import '../users/all_users_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with AppDisposableMixin {
  int _currentIndex = 0;
  final Map<int, Widget> _screenCache = {};

  // Lazy load screens for better performance
  Widget _getScreen(int index) {
    if (_screenCache.containsKey(index)) {
      return _screenCache[index]!;
    }

    Widget screen;
    switch (index) {
      case 0:
        screen = const AllUsersScreen();
        break;
      case 1:
        screen = const ChatListScreen();
        break;
      case 2:
        screen = const EnhancedEventsScreen();
        break;
      case 3:
        screen = const SettingsScreen();
        break;
      default:
        screen = const AllUsersScreen();
    }

    // Cache the screen for better performance
    _screenCache[index] = screen;
    return screen;
  }


  @override
  void initState() {
    super.initState();
    PerformanceMonitor().startOperation('home_screen_init');
    
    // Pre-load the first screen
    _getScreen(0);
    
    PerformanceMonitor().endOperation('home_screen_init');
  }

  @override
  void dispose() {
    // Clear screen cache to free memory
    _screenCache.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    PerformanceMonitor().startOperation('home_screen_build');
    
    final scaffold = Scaffold(
      drawer: const AppDrawer(),
      body: RepaintBoundary(
        child: _getScreen(_currentIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          PerformanceMonitor().startOperation('tab_switch');
          setState(() => _currentIndex = index);
          PerformanceMonitor().endOperation('tab_switch');
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.event), label: 'Profile '),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chats'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Events'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
    
    PerformanceMonitor().endOperation('home_screen_build');
    return scaffold;
  }
}
