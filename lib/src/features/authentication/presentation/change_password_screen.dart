import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../common_widgets/glass_container.dart';
import '../../authentication/data/auth_repository.dart';
import '../../../theme/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        final newPassword = _passwordController.text;
        
        // Update Password in Firebase
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await user.updatePassword(newPassword);
          
          // Update DB flag
          final supabase = Supabase.instance.client;
          await supabase.from('profiles').update({
            'must_change_password': false,
          }).eq('id', user.uid);

          if (mounted) {
             ScaffoldMessenger.of(context).showSnackBar(
               const SnackBar(content: Text('Password updated successfully')),
             );
             // Sign out to force re-login
             await ref.read(authRepositoryProvider).signOut();
             if (mounted) {
               context.go('/login');
             } 
          }
        }
      } catch (e) {
        setState(() {
          _errorMessage = e.toString();
        });
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Change Password'),
        centerTitle: true,
      ),
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: GlassContainer(
                 child: Padding(
                   padding: const EdgeInsets.all(24.0),
                   child: Form(
                     key: _formKey,
                     child: Column(
                       mainAxisSize: MainAxisSize.min,
                       children: [
                         const Icon(Icons.lock_reset, size: 64, color: AppTheme.primaryOrange),
                         const SizedBox(height: 16),
                         Text(
                           'Security Update Required',
                           style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                           textAlign: TextAlign.center,
                         ),
                         const SizedBox(height: 8),
                         const Text(
                           'Please set a new secure password for your account.',
                           textAlign: TextAlign.center,
                         ),
                         const SizedBox(height: 32),
                         TextFormField(
                           controller: _passwordController,
                           decoration: const InputDecoration(
                             labelText: 'New Password',
                             prefixIcon: Icon(Icons.lock_outline),
                             filled: true,
                           ),
                           obscureText: true,
                           validator: (value) {
                             if (value == null || value.length < 6) {
                               return 'Password must be at least 6 characters';
                             }
                             return null;
                           },
                         ),
                         const SizedBox(height: 16),
                         TextFormField(
                           controller: _confirmController,
                           decoration: const InputDecoration(
                             labelText: 'Confirm Password',
                             prefixIcon: Icon(Icons.lock_outline),
                             filled: true,
                           ),
                           obscureText: true,
                           validator: (value) {
                             if (value != _passwordController.text) {
                               return 'Passwords do not match';
                             }
                             return null;
                           },
                         ),
                         const SizedBox(height: 24),
                         if (_errorMessage != null)
                           Container(
                             padding: const EdgeInsets.all(8),
                             color: Colors.red.withOpacity(0.1),
                             child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                           ),
                         const SizedBox(height: 16),
                         SizedBox(
                           width: double.infinity,
                           child: ElevatedButton(
                             onPressed: _isLoading ? null : _submit,
                             child: _isLoading ? const CircularProgressIndicator.adaptive() : const Text('Update Password'),
                           ),
                         ),
                       ],
                     ),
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
