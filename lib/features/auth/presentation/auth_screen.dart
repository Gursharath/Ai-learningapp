import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/providers.dart';
import '../../../core/models/models.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isSignUp = false;
  bool _forgotPassword = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final authNotifier = ref.read(authProvider.notifier);

    if (_isSignUp) {
      await authNotifier.register(
        _emailController.text.trim(),
        _passwordController.text.trim(),
        _nameController.text.trim(),
      );
    } else {
      await authNotifier.login(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<UserProfile?>>(authProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString().replaceAll('Exception: ', '')),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    final authState = ref.watch(authProvider);
    final size = MediaQuery.of(context).size;

    if (authState.isLoading && authState.valueOrNull == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF070A13),
        body: Center(
          child: CircularProgressIndicator(
            color: AppTheme.primaryCyan,
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient Surfacing
          Container(
            width: double.infinity,
            height: double.infinity,
            color: const Color(0xFF070A13),
          ),
          Positioned(
            top: -size.height * 0.2,
            right: -size.width * 0.2,
            child: Container(
              width: size.width * 0.8,
              height: size.width * 0.8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.primaryIndigo.withValues(alpha: 0.15),
              ),
            ),
          ),
          Positioned(
            bottom: -size.height * 0.2,
            left: -size.width * 0.2,
            child: Container(
              width: size.width * 0.8,
              height: size.width * 0.8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.primaryCyan.withValues(alpha: 0.15),
              ),
            ),
          ),
          
          // Form Content
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand Logo Area
                    Icon(
                      Icons.insights,
                      size: 64,
                      color: AppTheme.primaryCyan,
                    ).animate().scale(delay: 200.ms, duration: 400.ms),
                    const SizedBox(height: 16),
                    Text(
                      'LearnFlow AI',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                            fontSize: 36,
                          ),
                    ).animate().fade(duration: 400.ms),
                    Text(
                      'Your Smart Personalized Study Engine',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white60,
                          ),
                    ),
                    const SizedBox(height: 36),

                    // Glassmorphic Card Form
                    Container(
                      padding: const EdgeInsets.all(28.0),
                      decoration: AppTheme.glassDecoration(context: context, opacity: 0.05),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _isSignUp ? 'Create Account' : (_forgotPassword ? 'Reset Password' : 'Sign In'),
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 24),

                            if (_isSignUp) ...[
                              TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(
                                  labelText: 'Full Name',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                                validator: (val) => val == null || val.isEmpty ? 'Enter your name' : null,
                              ),
                              const SizedBox(height: 16),
                            ],

                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email Address',
                                prefixIcon: Icon(Icons.mail_outline),
                              ),
                              validator: (val) => val == null || !val.contains('@') ? 'Enter a valid email' : null,
                            ),
                            const SizedBox(height: 16),

                            if (!_forgotPassword) ...[
                              TextFormField(
                                controller: _passwordController,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: Icon(Icons.lock_outline),
                                ),
                                validator: (val) => val == null || val.length < 6 ? 'Password must be 6+ chars' : null,
                              ),
                              const SizedBox(height: 10),
                              
                              if (!_isSignUp)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => setState(() => _forgotPassword = true),
                                    child: const Text('Forgot Password?', style: TextStyle(color: AppTheme.primaryCyan)),
                                  ),
                                ),
                            ],

                            const SizedBox(height: 24),

                            if (authState.isLoading)
                              const Center(
                                child: CircularProgressIndicator(color: AppTheme.primaryCyan),
                              )
                            else
                              ElevatedButton(
                                onPressed: _submit,
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: Text(_isSignUp ? 'Sign Up' : (_forgotPassword ? 'Send Reset Link' : 'Sign In')),
                              ),
                          ],
                        ),
                      ),
                    ).animate().slideY(begin: 0.1, duration: 400.ms),

                    const SizedBox(height: 24),

                    // Toggle Button
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _isSignUp ? 'Already have an account? ' : 'New to LearnFlow? ',
                          style: const TextStyle(color: Colors.white54),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              if (_forgotPassword) {
                                _forgotPassword = false;
                              } else {
                                _isSignUp = !_isSignUp;
                              }
                            });
                          },
                          child: Text(
                            _isSignUp ? 'Sign In' : (_forgotPassword ? 'Back to Login' : 'Create One'),
                            style: const TextStyle(
                              color: AppTheme.primaryCyan,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
