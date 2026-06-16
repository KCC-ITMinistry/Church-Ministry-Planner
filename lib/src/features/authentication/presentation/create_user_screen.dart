import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../common_widgets/glass_container.dart';
import '../../authentication/data/auth_repository.dart';
import '../../../theme/app_theme.dart';

class CreateUserScreen extends ConsumerStatefulWidget {
  const CreateUserScreen({super.key});

  @override
  ConsumerState<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends ConsumerState<CreateUserScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        // Use adminCreateUser to avoid logging out the admin
        await ref.read(authRepositoryProvider).adminCreateUser(
          _emailController.text,
          _passwordController.text,
          _nameController.text,
        );

        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('User created successfully. They will be prompted to change password on login.')),
           );
           context.pop(); 
        }
      } catch (e) {
        String msg = e.toString();
        // Check for specific Firebase Auth error codes if we can inspect the exception object
        // Since we are catching generally, we look for string signatures if 'e' is not typed,
        // or we rely on 'e' being dynamic/Object.
        // Assuming e might be FirebaseAuthException but we don't have the import here easily without checking.
        // Simple string check is safer or regex.
        if (msg.contains('email-already-in-use')) {
           msg = 'This email is already registered. Please use a different email or ask the user to login.';
        }
        
        setState(() {
          _errorMessage = msg;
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

    return Scaffold(
      extendBodyBehindAppBar: true, 
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              title: Text('Add New User', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
              centerTitle: true,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              pinned: true,
              iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
              flexibleSpace: Container(
                 decoration: AppTheme.getBackgroundDecoration(context),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: SingleChildScrollView(
                   padding: const EdgeInsets.all(16),
                   child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: GlassContainer(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Create User Account',
                                style: theme.textTheme.headlineSmall,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                               Text(
                                'Only IT Admins can create new accounts.',
                                style: theme.textTheme.bodyMedium?.copyWith(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 24),
                              TextFormField(
                                 controller: _nameController,
                                 decoration: const InputDecoration(
                                   labelText: 'Full Name',
                                   prefixIcon: Icon(Icons.person),
                                   filled: true,
                                 ),
                                 validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                 controller: _emailController,
                                 decoration: const InputDecoration(
                                   labelText: 'Email',
                                   prefixIcon: Icon(Icons.email),
                                   filled: true,
                                 ),
                                 validator: (v) => v?.isNotEmpty == true ? null : 'Required',
                              ),
                              const SizedBox(height: 16),
                               TextFormField(
                                 controller: _passwordController,
                                 decoration: const InputDecoration(
                                   labelText: 'Generic Password',
                                   prefixIcon: Icon(Icons.lock),
                                   filled: true,
                                   helperText: 'User will be forced to change this on first login.'
                                 ),
                                 obscureText: false, 
                                 validator: (v) => (v?.length ?? 0) >= 6 ? null : 'Min 6 chars',
                              ),
                              const SizedBox(height: 24),
                               if (_errorMessage != null)
                                 Padding(
                                   padding: const EdgeInsets.only(bottom: 16),
                                   child: Text(_errorMessage!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                                 ),
                              ElevatedButton(
                                onPressed: _isLoading ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                child: _isLoading 
                                  ? const CircularProgressIndicator.adaptive() 
                                  : const Text('Create Account'),
                              ),
                            ],
                          ),
                        ),
                      ),
                   ),
                ),
              ),
            ),
             SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 20)),
          ],
        ),
      ),
    );
  }
}
