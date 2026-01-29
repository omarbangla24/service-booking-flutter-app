import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_storage.dart';
import '../screens/dashboard_screen.dart';
import '../screens/booking_management_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/auth/login_screen.dart';

class CustomBottomNavigationBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  Future<void> _logout(BuildContext context) async {
    try {
      await ApiService.logout();
    } catch (_) {
      // ignore errors
    }
    await AuthStorage.clearAuth();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.1 * 255).round()),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(
              context,
              icon: Icons.home,
              index: 0,
              onPressed: () {
                if (currentIndex != 0) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const DashboardScreen()),
                    (route) => false,
                  );
                }
              },
            ),
            _buildNavItem(
              context,
              icon: Icons.receipt_long_outlined,
              index: 1,
              onPressed: () {
                if (currentIndex != 1) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const BookingManagementScreen(),
                    ),
                    (route) => false,
                  );
                }
              },
            ),
            _buildNavItem(
              context,
              icon: Icons.person_outline,
              index: 2,
              onPressed: () {
                if (currentIndex != 2) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    (route) => false,
                  );
                }
              },
            ),
            _buildNavItem(
              context,
              icon: Icons.logout,
              index: 3,
              onPressed: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required IconData icon,
    required int index,
    required VoidCallback onPressed,
  }) {
    final isActive = currentIndex == index;
    return IconButton(
      icon: Icon(icon),
      color: isActive ? Theme.of(context).primaryColor : Colors.grey,
      onPressed: onPressed,
    );
  }
}
