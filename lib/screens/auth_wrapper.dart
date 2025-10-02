import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:expense_tracker/screens/onboarding_screen.dart';
import 'package:expense_tracker/screens/login_screen.dart';
import 'package:expense_tracker/screens/main_navigation.dart';
import 'package:expense_tracker/services/user_profile_service.dart';
import 'package:expense_tracker/services/currency_formatter_service.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool? _showOnboarding;
  final UserProfileService _userProfileService = UserProfileService();

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  void _checkOnboardingStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
      
      if (mounted) {
        setState(() {
          _showOnboarding = !hasSeenOnboarding;
        });
      }
    } catch (e) {
      // If there's an error, assume onboarding is needed
      if (mounted) {
        setState(() {
          _showOnboarding = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while checking onboarding status
    if (_showOnboarding == null) {
      return _buildLoadingScreen(context);
    }

    // Use StreamBuilder to listen to auth state changes in real-time
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Show loading while waiting for auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingScreen(context);
        }

        final user = snapshot.data;

        // If user is signed in, initialize profile and show main navigation
        if (user != null) {
          // Initialize user profile and currency formatter in the background
          _userProfileService.initializeUserProfile();
          CurrencyFormatterService.initialize();
          return const MainNavigation();
        }

        // Show onboarding for first-time users
        if (_showOnboarding!) {
          return const OnboardingScreen();
        }

        // If user is not signed in, show login screen
        return const LoginScreen();
      },
    );
  }

  Widget _buildLoadingScreen(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_wallet,
              size: 80,
              color: Theme.of(context).primaryColor,
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Loading...',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
