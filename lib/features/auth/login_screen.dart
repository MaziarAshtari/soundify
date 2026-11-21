import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../widgets/soundify_logo.dart';
import 'forgot_password_screen.dart';
import 'otp_screen.dart';
import 'register_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  bool _bioLoading = false;

  @override
  void initState() {
    super.initState();
    final savedEmail = ref.read(preferencesServiceProvider).lastEmail ?? '';
    _emailController = TextEditingController(text: savedEmail);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final expiredMsg = ref.read(authProvider).sessionExpiredMessage;
      if (expiredMsg != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(expiredMsg)));
        ref.read(authProvider.notifier).clearSessionExpiredMessage();
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'account_not_verified') {
        final email = _emailController.text.trim();
        final password = _passwordController.text;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حساب شما نیاز به تأیید ایمیل دارد. کد تأیید ارسال می‌شود.')),
        );
        try {
          await ref.read(authProvider.notifier).requestOtp(email);
        } catch (_) {
        }
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OtpScreen(
              initialEmail: email,
              initialPassword: password,
              codeAlreadySent: true,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginWithBiometric() async {
    setState(() => _bioLoading = true);
    try {
      final ok = await ref.read(authProvider.notifier).loginWithBiometric();
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('احراز هویت بیومتریک تکمیل نشد')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _bioLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: SoundifyLogo(size: 72)),
                    const SizedBox(height: 20),
                    const Text(
                      'خوش آمدید',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'برای دسترسی به موسیقی‌ها و پلی‌لیست‌های خود وارد شوید',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.5, color: scheme.onSurface.withValues(alpha: 0.65)),
                    ),
                    const SizedBox(height: 30),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      textInputAction: TextInputAction.next,
                      validator: Validators.email,
                      decoration: const InputDecoration(
                        labelText: 'ایمیل',
                        hintText: 'example@mail.com',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textDirection: TextDirection.ltr,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: Validators.loginPassword,
                      decoration: InputDecoration(
                        labelText: 'رمز عبور',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: _loading
                            ? null
                            : () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ForgotPasswordScreen(initialEmail: _emailController.text.trim()),
                                  ),
                                );
                              },
                        child: const Text('رمز عبور را فراموش کرده‌اید؟'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _loading || _bioLoading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.4),
                            )
                          : const Text('ورود به حساب کاربری'),
                    ),
                    if (authState.canUseBiometricLogin) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _loading || _bioLoading ? null : _loginWithBiometric,
                        icon: _bioLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.fingerprint_rounded, size: 22),
                        label: const Text('ورود سریع با اثر انگشت / چهره'),
                      ),
                    ],
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _loading
                          ? null
                          : () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => OtpScreen(initialEmail: _emailController.text.trim()),
                                ),
                              );
                            },
                      icon: const Icon(Icons.mark_email_read_outlined, size: 20),
                      label: const Text('ورود / تأیید با کد یک‌بار مصرف (OTP)'),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'حساب کاربری ندارید؟',
                          style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.7)),
                        ),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
                                  );
                                },
                          child: const Text('ثبت‌نام کنید', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
