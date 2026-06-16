import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToHome();
  }

  _navigateToHome() async {
    await Future.delayed(const Duration(seconds: 2)); // Show splash for 2 seconds
    if (mounted) {
      context.go('/login'); // Or check auth state here if needed, but app redirection logic usually handles this.
      // Ideally, we should let the app's router redirect based on auth state.
      // If we just go to a route, the router's redirect logic should kick in.
      // But a better approach for GoRouter is to have the Splash screen as the initial route 
      // and then redirect from there once initialization is done. 
      // For now, simple navigation is a good start. 
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212), // AppTheme.deepCharcoal
      body: Center(
        child: Image.asset(
          'assets/LightSplash.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
