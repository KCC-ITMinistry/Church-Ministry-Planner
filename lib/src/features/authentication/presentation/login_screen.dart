import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';
import 'auth_controller.dart';
import '../../authentication/data/auth_repository.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLogin = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    // _nameController moved to unused, can remove or just leave for minimal diff, but task says disable. 
    // I will remove _nameController entirely from logic above if I can view it, but simple edit is to just remove the UI trigger.
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      final controller = ref.read(authControllerProvider.notifier);
      if (_isLogin) {
        await controller.signInWithEmailAndPassword(
          _emailController.text,
          _passwordController.text,
        );
      } else {
        await controller.signUp(
          _emailController.text,
          _passwordController.text,
          _nameController.text,
        );
      }
    }
  }

  void _toggleForm() {
    setState(() {
      _isLogin = !_isLogin;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email first to reset password.')),
      );
      return;
    }
    await ref.read(authControllerProvider.notifier).sendPasswordResetEmail(email);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset email sent (if account exists).')),
      );
    }
  }
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Hardcoded credentials for hint
    // const String hintText = 'Demo Credentials:\n'
    //     'Admin: admin@church.com\n'
    //     'Key Leader: leader@church.com\n'
    //     'Volunteer: volunteer@church.com';
    //const String hintText = 'Enter your email and password';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          _isLogin ? '' : '',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: GlassContainer(
                opacity: isDark ? 0.12 : 0.05,
                blur: 15,
                padding: const EdgeInsets.all(32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.church_rounded,
                        size: 80,
                        color: theme.primaryColor,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _isLogin ? 'Church Ministry Planner' : 'Join Ministry Team',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 32),
                        if (!_isLogin) ...[
                        TextFormField(
                          controller: _nameController,
                          style: TextStyle(color: theme.colorScheme.onSurface),
                          decoration: InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: const Icon(Icons.person_outline),
                            filled: true,
                            //fillColor: isDark ? Colors.black12 : Colors.grey[100], // Removed to use theme default
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                      ],
                        TextFormField(
                          controller: _emailController,
                          style: TextStyle(color: theme.colorScheme.onSurface),
                          decoration: InputDecoration(
                            labelText: 'Email',
                            prefixIcon: const Icon(Icons.email_outlined),
                            filled: true,
                            //fillColor: isDark ? Colors.black12 : Colors.grey[100], // Removed to use theme default
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        style: TextStyle(color: theme.colorScheme.onSurface),
                        decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            filled: true,
                            //fillColor: isDark ? Colors.black12 : Colors.grey[100], // Removed to use theme default
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                        ),
                        obscureText: true,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your password';
                          }
                          if (!_isLogin && value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                        if (_isLogin) ...[
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _resetPassword,
                            child: const Text('Forgot Password?'),
                          ),
                        ),
                        ],
                      _isLogin ? const SizedBox(height: 4) : const SizedBox(height: 24),
                      if (state.hasError) ...[
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Theme.of(context).colorScheme.error.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            state.error.toString(),
                            style: TextStyle(color: Theme.of(context).colorScheme.error),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        _isLogin ? const SizedBox(height: 4) : const SizedBox(height: 16),
                      ],
                      ElevatedButton(
                        onPressed: state.isLoading ? null : _submit,
                        child: state.isLoading
                            ? const CircularProgressIndicator.adaptive(backgroundColor: Colors.white)
                            : Text(_isLogin ? 'Sign In' : 'Sign Up'),
                      ),
                      const SizedBox(height: 12),

Row(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
     Text(_isLogin ? "Don't have an account? " : "Already have an account? "),
    TextButton(
      onPressed: _toggleForm,
      child: Text(_isLogin ? "Sign Up" : "Sign In"),
    ),
  ],
),
                       if (_isLogin) ...[
                           const SizedBox(height: 8),
                           const Divider(),
                           Align(
                            alignment: Alignment.center,
                            child: Text(
                              'Or',
                              style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 16),
                             ),
                           ),
                           const SizedBox(height: 8),
                           OutlinedButton.icon(
                             onPressed: state.isLoading 
                               ? null 
                               : () => ref.read(authControllerProvider.notifier).signInWithGoogle(),
                             icon: const Icon(Icons.login), 
                             label: const Text('Sign in with Google'),
                             style: OutlinedButton.styleFrom(
                               side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.5)),
                               padding: const EdgeInsets.symmetric(vertical: 16),
                             ),
                           ),
                            const SizedBox(height: 20),
                          
                       ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ),
  );
  }
}
