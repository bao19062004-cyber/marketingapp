import 'package:flutter/material.dart';
import 'post_screen.dart';
import 'inbox_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  // Lưu trữ Token và ID tập trung để dùng chung giữa các Tab
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _fbPageIdController = TextEditingController();
  final TextEditingController _igBusIdController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      // TAB 1: ĐĂNG BÀI
      PostScreen(
        tokenController: _tokenController,
        fbPageIdController: _fbPageIdController,
        igBusIdController: _igBusIdController,
      ),
      // TAB 2: INBOX FACEBOOK
      InboxScreen(
        token: _tokenController.text,
        fbPageId: _fbPageIdController.text,
        igBusId: _igBusIdController.text,
        isInstagram: false,
      ),
      // TAB 3: INBOX INSTAGRAM
      InboxScreen(
        token: _tokenController.text,
        fbPageId: _fbPageIdController.text,
        igBusId: _igBusIdController.text,
        isInstagram: true,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: Colors.cyanAccent,
          unselectedItemColor: Colors.white24,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.post_add_rounded), label: "Đăng bài"),
            BottomNavigationBarItem(icon: Icon(Icons.facebook), label: "FB Inbox"),
            BottomNavigationBarItem(icon: Icon(Icons.camera_alt), label: "IG Inbox"),
          ],
        ),
      ),
    );
  }
}
