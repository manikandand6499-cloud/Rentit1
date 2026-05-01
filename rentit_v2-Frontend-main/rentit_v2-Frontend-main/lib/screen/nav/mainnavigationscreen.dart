import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'package:rentit/main/AiSearchSheet.dart';
import 'package:rentit/main/ChatListScreen.dart';
import 'package:rentit/main/ViewAllpropertys.dart';
import 'package:rentit/main/rental_home.dart';
import 'package:rentit/main/MyActivityScreen.dart';
import 'package:rentit/screen/account_screen.dart';
import 'package:rentit/Locations/LocationScreen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    RentHomeScreen(),
    MyActivityScreen(),
    ChatListScreen(),
    AccountScreen(),
  ];

  static const Color activeColor = Color(0xFF00665C);
  static const Color inactiveColor = Color(0xFF1A1A1A);

  void _onTap(int index) {
    if (_currentIndex == index) return;

    setState(() {
      _currentIndex = index;
    });
  }

  Widget _navItem({
    required String icon,
    required String activeIcon,
    required String label,
    required int index,
  }) {
    final isSelected = _currentIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => _onTap(index),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 3,
              width: isSelected ? 40 : 0,
              decoration: BoxDecoration(
                color: activeColor,
                borderRadius: BorderRadius.circular(10),
              ),
            ),

            AnimatedScale(
              scale: isSelected ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: SvgPicture.asset(
                isSelected ? activeIcon : icon,
                height: 24,
                colorFilter: ColorFilter.mode(
                  isSelected ? activeColor : inactiveColor,
                  BlendMode.srcIn,
                ),
              ),
            ),

            const SizedBox(height: 4),

            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFFE5E5E5))),
          ),
          child: Row(
            children: [
              _navItem(
                icon: "assets/Unclick_NavBar/solar_home-2-linear.svg",
                activeIcon: "assets/Click_NavBar/solar_home-2-linear.svg",
                label: "Home",
                index: 0,
              ),
              _navItem(
                icon: "assets/Unclick_NavBar/lucide_heart.svg",
                activeIcon: "assets/Click_NavBar/lucide_heart.svg",
                label: "Saved",
                index: 1,
              ),
              _navItem(
                icon: "assets/Unclick_NavBar/solar_point-on-map-linear.svg",
                activeIcon: "assets/Click_NavBar/solar_point-on-map-linear.svg",
                label: "Map",
                index: 2,
              ),
              _navItem(
                icon: "assets/Unclick_NavBar/iconamoon_profile-thin.svg",
                activeIcon: "assets/Click_NavBar/iconamoon_profile-thin.svg",
                label: "Profile",
                index: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      /// 🔥 Screens
      body: IndexedStack(index: _currentIndex, children: _pages),

      /// ✅ WhatsApp Style FAB
      floatingActionButton: FloatingActionButton(
        heroTag: "fab",
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => const AiSearchSheet(),
          );
        },
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          height: 72,
          width: 72,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            // gradient: LinearGradient(
            //   colors: [Color(0xFF6A5AE0), Color(0xFF00A8A8)],
            //   begin: Alignment.topLeft,
            //   end: Alignment.bottomRight,
            // ),
          ),
          child: Center(child: Image.asset("assets/floating_icon/ai_icon.png")),
        ),
      ),

      /// ✅ Bottom Right Position (IMPORTANT)
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      /// 🔥 Bottom Nav
      bottomNavigationBar: _buildBottomNav(),
    );
  }
}