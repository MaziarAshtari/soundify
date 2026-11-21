import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/premium_ui.dart';
import '../../widgets/soundify_logo.dart';
import 'otp_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _loading = false;

  @override
  void dispose() {
    _displayNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    try {
      await ref.read(authProvider.notifier).register(
            email: email,
            username: _usernameController.text.trim(),
            password: password,
            displayName: _displayNameController.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ثبت‌نام انجام شد. کد تأیید ۶ رقمی به ایمیل شما ارسال گردید.')),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OtpScreen(
            initialEmail: email,
            initialPassword: password,
            codeAlreadySent: true,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  _PasswordStrength _evaluatePassword(String password, bool isDark) {
    if (password.isEmpty) {
      return const _PasswordStrength(level: 0, label: '', color: Colors.transparent);
    }
    var score = 0;
    final hasLength = password.length >= 8;
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
    final hasDigit = RegExp(r'\d').hasMatch(password);
    final hasMixedCase = RegExp(r'[A-Z]').hasMatch(password) && RegExp(r'[a-z]').hasMatch(password);
    final hasSymbol = RegExp(r'[^A-Za-z0-9]').hasMatch(password);

    if (hasLength) score++;
    if (hasLetter && hasDigit) score++;
    if (password.length >= 10 && hasMixedCase) score++;
    if (hasSymbol || password.length >= 14) score++;

    final level = score.clamp(1, 4);
    final strongColor = isDark ? const Color(0xFF06D6F2) : const Color(0xFF0891B2);
    final bestColor = isDark ? AppColors.primaryDark : AppColors.success;

    return switch (level) {
      1 => const _PasswordStrength(level: 1, label: 'ضعیف', color: AppColors.danger),
      2 => const _PasswordStrength(level: 2, label: 'متوسط', color: AppColors.warning),
      3 => _PasswordStrength(level: 3, label: 'قوی', color: strongColor),
      _ => _PasswordStrength(level: 4, label: 'بسیار قوی', color: bestColor),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final secondary = isDark ? AppColors.secondaryDark : AppColors.secondaryLight;
    final cyan = isDark ? const Color(0xFF06D6F2) : const Color(0xFF0891B2);
    final password = _passwordController.text;
    final strength = _evaluatePassword(password, isDark);

    return Scaffold(
      body: AmbientBackground(
        accentColor: secondary,
        secondaryColor: primary,
        intensity: isDark ? 1.05 : 0.85,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    PressScale(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: GlassCard(
                        borderRadius: 14,
                        blur: 10,
                        padding: const EdgeInsets.all(10),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'ایجاد حساب کاربری',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SoundifyLogo(size: 36, showGlow: false),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'اطلاعات خود را وارد کنید تا کد تأیید به ایمیل شما ارسال شود.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: scheme.onSurface.withValues(alpha: 0.72),
                              height: 1.65,
                            ),
                          ),
                          const SizedBox(height: 18),
                          GlassCard(
                            borderRadius: 24,
                            blur: 16,
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                            borderColor: secondary.withValues(alpha: isDark ? 0.26 : 0.18),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextFormField(
                                    controller: _displayNameController,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'نام نمایشی (اختیاری)',
                                      prefixIcon: Icon(Icons.badge_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _usernameController,
                                    textDirection: TextDirection.ltr,
                                    textInputAction: TextInputAction.next,
                                    validator: Validators.username,
                                    decoration: const InputDecoration(
                                      labelText: 'نام کاربری',
                                      hintText: 'music_lover',
                                      prefixIcon: Icon(Icons.alternate_email_rounded),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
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
                                    textInputAction: TextInputAction.next,
                                    validator: Validators.password,
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      labelText: 'رمز عبور',
                                      helperText: 'حداقل ۸ کاراکتر شامل حروف انگلیسی و عدد',
                                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                        onPressed: () =>
                                            setState(() => _obscurePassword = !_obscurePassword),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _PasswordStrengthBar(
                                    password: password,
                                    strength: strength,
                                    isDark: isDark,
                                    primary: primary,
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _confirmController,
                                    obscureText: _obscureConfirm,
                                    textDirection: TextDirection.ltr,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submit(),
                                    validator: Validators.confirmPassword(() => _passwordController.text),
                                    decoration: InputDecoration(
                                      labelText: 'تکرار رمز عبور',
                                      prefixIcon: const Icon(Icons.lock_reset_rounded),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscureConfirm
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                        onPressed: () =>
                                            setState(() => _obscureConfirm = !_obscureConfirm),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  GradientButton(
                                    onPressed: _loading ? null : _submit,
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
                                            'ثبت‌نام و دریافت کد تأیید',
                                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 4,
                            children: [
                              Text(
                                'قبلاً ثبت‌نام کرده‌اید؟',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: scheme.onSurface.withValues(alpha: 0.7),
                                ),
                              ),
                              TextButton(
                                onPressed: _loading ? null : () => Navigator.of(context).pop(),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  'ورود',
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
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordStrength {
  const _PasswordStrength({
    required this.level,
    required this.label,
    required this.color,
  });

  final int level;
  final String label;
  final Color color;
}

class _PasswordStrengthBar extends StatelessWidget {
  const _PasswordStrengthBar({
    required this.password,
    required this.strength,
    required this.isDark,
    required this.primary,
  });

  final String password;
  final _PasswordStrength strength;
  final bool isDark;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasLength = password.length >= 8;
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
    final hasDigit = RegExp(r'\d').hasMatch(password);
    final inactiveColor = scheme.onSurface.withValues(alpha: isDark ? 0.12 : 0.1);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: isDark
            ? AppColors.darkSurface.withValues(alpha: 0.52)
            : AppColors.lightSurfaceHigh.withValues(alpha: 0.7),
        border: Border.all(
          color: strength.level > 0
              ? strength.color.withValues(alpha: 0.32)
              : scheme.onSurface.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'قدرت رمز عبور',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  strength.level > 0 ? strength.label : 'وارد نشده',
                  key: ValueKey<String>(strength.label),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: strength.level > 0
                        ? strength.color
                        : scheme.onSurface.withValues(alpha: 0.42),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(4, (index) {
              final active = index < strength.level;
              return Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: index < 3 ? 6 : 0),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: active ? strength.color : inactiveColor,
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color: strength.color.withValues(alpha: isDark ? 0.45 : 0.25),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _RuleChip(label: '۸+ کاراکتر', met: hasLength, activeColor: primary),
              _RuleChip(label: 'حروف انگلیسی', met: hasLetter, activeColor: primary),
              _RuleChip(label: 'عدد', met: hasDigit, activeColor: primary),
            ],
          ),
        ],
      ),
    );
  }
}

class _RuleChip extends StatelessWidget {
  const _RuleChip({
    required this.label,
    required this.met,
    required this.activeColor,
  });

  final String label;
  final bool met;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: met ? activeColor.withValues(alpha: 0.14) : Colors.transparent,
        border: Border.all(
          color: met ? activeColor.withValues(alpha: 0.45) : scheme.onSurface.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 12,
            color: met ? activeColor : scheme.onSurface.withValues(alpha: 0.42),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: met ? FontWeight.w600 : FontWeight.w400,
              color: met ? activeColor : scheme.onSurface.withValues(alpha: 0.56),
            ),
          ),
        ],
      ),
    );
  }
}
