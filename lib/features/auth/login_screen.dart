import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/core_providers.dart';
import '../../widgets/premium_ui.dart';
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
        } catch (_) {}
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final secondary = isDark ? AppColors.secondaryDark : AppColors.secondaryLight;
    final cyan = isDark ? const Color(0xFF06D6F2) : const Color(0xFF0891B2);

    return Scaffold(
      body: AmbientBackground(
        accentColor: primary,
        secondaryColor: secondary,
        intensity: isDark ? 1.1 : 0.85,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              primary.withValues(alpha: isDark ? 0.22 : 0.14),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: const SoundifyLogo(size: 74, showGlow: true),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'خوش آمدید',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 27, fontWeight: FontWeight.w700, letterSpacing: -0.3),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'برای دسترسی به موسیقی‌ها و پلی‌لیست‌های خود وارد شوید',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: scheme.onSurface.withValues(alpha: 0.68),
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 24),
                    GlassCard(
                      borderRadius: 24,
                      blur: 16,
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                      borderColor: primary.withValues(alpha: isDark ? 0.22 : 0.16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton(
                                onPressed: _loading
                                    ? null
                                    : () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => ForgotPasswordScreen(
                                              initialEmail: _emailController.text.trim(),
                                            ),
                                          ),
                                        );
                                      },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  'رمز عبور را فراموش کرده‌اید؟',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            GradientButton(
                              onPressed: _loading || _bioLoading ? null : _submit,
                              height: 54,
                              borderRadius: 16,
                              colors: [primary, cyan],
                              child: _loading
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.4,
                                        color: primary,
                                      ),
                                    )
                                  : const Text(
                                      'ورود به حساب کاربری',
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 1,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  scheme.onSurface.withValues(alpha: 0.16),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'یا ورود سریع',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: scheme.onSurface.withValues(alpha: 0.56),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 1,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  scheme.onSurface.withValues(alpha: 0.16),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (authState.canUseBiometricLogin) ...[
                      _BiometricPillButton(
                        loading: _bioLoading,
                        disabled: _loading || _bioLoading,
                        primary: primary,
                        cyan: cyan,
                        isDark: isDark,
                        onTap: _loginWithBiometric,
                      ),
                      const SizedBox(height: 12),
                    ],
                    _OtpActionPill(
                      disabled: _loading,
                      secondary: secondary,
                      isDark: isDark,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => OtpScreen(initialEmail: _emailController.text.trim()),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        Text(
                          'حساب کاربری ندارید؟',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: scheme.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
                                  );
                                },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'ثبت‌نام کنید',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: primary,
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
        ),
      ),
    );
  }
}

class _BiometricPillButton extends StatelessWidget {
  const _BiometricPillButton({
    required this.loading,
    required this.disabled,
    required this.primary,
    required this.cyan,
    required this.isDark,
    required this.onTap,
  });

  final bool loading;
  final bool disabled;
  final Color primary;
  final Color cyan;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Opacity(
      opacity: disabled && !loading ? 0.55 : 1.0,
      child: PressScale(
        onTap: disabled ? null : onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
              colors: [
                primary.withValues(alpha: isDark ? 0.22 : 0.14),
                cyan.withValues(alpha: isDark ? 0.16 : 0.1),
              ],
            ),
            border: Border.all(
              color: primary.withValues(alpha: isDark ? 0.55 : 0.42),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: isDark ? 0.24 : 0.14),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [primary, cyan]),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.45),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Center(
                  child: loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.fingerprint_rounded, size: 22, color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'ورود سریع با اثر انگشت / چهره',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OtpActionPill extends StatelessWidget {
  const _OtpActionPill({
    required this.disabled,
    required this.secondary,
    required this.isDark,
    required this.onTap,
  });

  final bool disabled;
  final Color secondary;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Opacity(
      opacity: disabled ? 0.55 : 1.0,
      child: PressScale(
        onTap: disabled ? null : onTap,
        child: GlassCard(
          borderRadius: 18,
          blur: 12,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          borderColor: secondary.withValues(alpha: isDark ? 0.34 : 0.24),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: secondary.withValues(alpha: isDark ? 0.2 : 0.12),
                ),
                child: Icon(Icons.mark_email_read_outlined, size: 20, color: secondary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'ورود / تأیید با کد یک‌بار مصرف (OTP)',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface.withValues(alpha: 0.92),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: scheme.onSurface.withValues(alpha: 0.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
