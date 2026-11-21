import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/premium_ui.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({
    super.key,
    this.initialEmail = '',
    this.initialPassword,
    this.codeAlreadySent = false,
  });

  final String initialEmail;
  final String? initialPassword;
  final bool codeAlreadySent;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> with SingleTickerProviderStateMixin {
  final _emailFormKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _codeController = TextEditingController();
  final _otpFocusNode = FocusNode();
  late final AnimationController _cursorController;

  late bool _codeSent;
  bool _sending = false;
  bool _verifying = false;
  int _secondsRemaining = 0;
  int _countdownTotal = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
    _codeSent = widget.codeAlreadySent;
    _cursorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..repeat(reverse: true);
    _otpFocusNode.addListener(_onFocusChange);
    if (_codeSent) {
      _startCountdown(60);
    }
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpFocusNode.removeListener(_onFocusChange);
    _otpFocusNode.dispose();
    _cursorController.dispose();
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();
    final safeSeconds = seconds > 0 ? seconds : 60;
    setState(() {
      _secondsRemaining = seconds;
      _countdownTotal = safeSeconds;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  Future<void> _requestCode() async {
    if (!_codeSent && !(_emailFormKey.currentState?.validate() ?? false)) return;
    final emailError = Validators.email(_emailController.text);
    if (emailError != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(emailError)));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    try {
      final delivery = await ref.read(authProvider.notifier).requestOtp(_emailController.text.trim());
      if (!mounted) return;
      setState(() => _codeSent = true);
      _startCountdown(delivery.resendAfter);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('کد تأیید ۶ رقمی به ایمیل شما ارسال شد')),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _otpFocusNode.requestFocus();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verify() async {
    if (!(_otpFormKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _verifying = true);
    try {
      final loggedIn = await ref.read(authProvider.notifier).verifyOtp(
            email: _emailController.text.trim(),
            code: normalizeDigits(_codeController.text.trim()),
            password: widget.initialPassword,
          );
      if (!mounted) return;
      if (loggedIn) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حساب کاربری تأیید شد. خوش آمدید!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ایمیل شما با موفقیت تأیید شد. اکنون با ایمیل و رمز عبور وارد شوید.')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                        'تأیید با کد یک‌بار مصرف',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    primary.withValues(alpha: isDark ? 0.24 : 0.16),
                                    secondary.withValues(alpha: isDark ? 0.08 : 0.04),
                                    Colors.transparent,
                                  ],
                                ),
                                border: Border.all(
                                  color: primary.withValues(alpha: isDark ? 0.35 : 0.24),
                                  width: 1.3,
                                ),
                              ),
                              child: Center(
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [primary, cyan],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: primary.withValues(alpha: isDark ? 0.42 : 0.26),
                                        blurRadius: 20,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    _codeSent
                                        ? Icons.pin_outlined
                                        : Icons.mark_email_read_rounded,
                                    size: 32,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            _codeSent ? 'کد تأیید را وارد کنید' : 'دریافت کد تأیید ایمیل',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _codeSent
                                ? 'کد ۶ رقمی ارسال‌شده به ${_emailController.text.trim()} را وارد نمایید.'
                                : 'ایمیل حساب خود را وارد کنید تا کد ۶ رقمی یک‌بار مصرف برای شما ارسال شود.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: scheme.onSurface.withValues(alpha: 0.7),
                              height: 1.65,
                            ),
                          ),
                          const SizedBox(height: 24),
                          GlassCard(
                            borderRadius: 24,
                            blur: 16,
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                            borderColor: primary.withValues(alpha: isDark ? 0.24 : 0.18),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: !_codeSent
                                  ? Form(
                                      key: _emailFormKey,
                                      child: Column(
                                        key: const ValueKey<String>('otp_email_step'),
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          TextFormField(
                                            controller: _emailController,
                                            keyboardType: TextInputType.emailAddress,
                                            textDirection: TextDirection.ltr,
                                            textInputAction: TextInputAction.done,
                                            onFieldSubmitted: (_) => _requestCode(),
                                            validator: Validators.email,
                                            decoration: const InputDecoration(
                                              labelText: 'ایمیل',
                                              hintText: 'example@mail.com',
                                              prefixIcon: Icon(Icons.email_outlined),
                                            ),
                                          ),
                                          const SizedBox(height: 20),
                                          GradientButton(
                                            onPressed: _sending ? null : _requestCode,
                                            height: 54,
                                            borderRadius: 16,
                                            colors: [primary, cyan],
                                            child: _sending
                                                ? SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child: CircularProgressIndicator(
                                                      strokeWidth: 2.4,
                                                      color: primary,
                                                    ),
                                                  )
                                                : const Text(
                                                    'ارسال کد تأیید',
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : Form(
                                      key: _otpFormKey,
                                      child: Column(
                                        key: const ValueKey<String>('otp_code_step'),
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Center(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 7,
                                              ),
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(20),
                                                color: primary.withValues(alpha: isDark ? 0.14 : 0.1),
                                                border: Border.all(
                                                  color: primary.withValues(alpha: 0.3),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.alternate_email_rounded,
                                                    size: 15,
                                                    color: primary,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Flexible(
                                                    child: Text(
                                                      _emailController.text.trim(),
                                                      textDirection: TextDirection.ltr,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight: FontWeight.w600,
                                                        color: scheme.onSurface.withValues(alpha: 0.88),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 18),
                                          Text(
                                            'کد ۶ رقمی',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: scheme.onSurface.withValues(alpha: 0.72),
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          _OtpGlassCellsField(
                                            controller: _codeController,
                                            focusNode: _otpFocusNode,
                                            cursorAnimation: _cursorController,
                                            primary: primary,
                                            cyan: cyan,
                                            isDark: isDark,
                                            onChanged: () => setState(() {}),
                                            onSubmitted: _verify,
                                          ),
                                          const SizedBox(height: 22),
                                          GradientButton(
                                            onPressed: _verifying ? null : _verify,
                                            height: 54,
                                            borderRadius: 16,
                                            colors: [primary, cyan],
                                            child: _verifying
                                                ? SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child: CircularProgressIndicator(
                                                      strokeWidth: 2.4,
                                                      color: primary,
                                                    ),
                                                  )
                                                : const Text(
                                                    'تأیید کد',
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                          ),
                                          const SizedBox(height: 18),
                                          Center(
                                            child: _ResendCountdownPill(
                                              secondsRemaining: _secondsRemaining,
                                              totalSeconds: _countdownTotal,
                                              loading: _sending,
                                              primary: primary,
                                              isDark: isDark,
                                              onResend: _requestCode,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Center(
                                            child: TextButton.icon(
                                              onPressed: () {
                                                _timer?.cancel();
                                                setState(() {
                                                  _codeSent = false;
                                                  _secondsRemaining = 0;
                                                  _codeController.clear();
                                                });
                                              },
                                              icon: Icon(
                                                Icons.edit_outlined,
                                                size: 16,
                                                color: scheme.onSurface.withValues(alpha: 0.7),
                                              ),
                                              label: Text(
                                                'تغییر آدرس ایمیل',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: scheme.onSurface.withValues(alpha: 0.78),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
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

class _OtpGlassCellsField extends StatelessWidget {
  const _OtpGlassCellsField({
    required this.controller,
    required this.focusNode,
    required this.cursorAnimation,
    required this.primary,
    required this.cyan,
    required this.isDark,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final Animation<double> cursorAnimation;
  final Color primary;
  final Color cyan;
  final bool isDark;
  final VoidCallback onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final digits = normalizeDigits(controller.text);

    return FormField<String>(
      initialValue: controller.text,
      validator: (_) => Validators.otp(controller.text),
      builder: (fieldState) {
        final hasError = fieldState.hasError;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 58,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      children: List.generate(6, (index) {
                        final isFilled = index < digits.length;
                        final isCurrent = focusNode.hasFocus &&
                            (index == digits.length || (digits.length >= 6 && index == 5));
                        final borderColor = hasError
                            ? AppColors.danger
                            : isCurrent
                                ? primary
                                : isFilled
                                    ? primary.withValues(alpha: isDark ? 0.6 : 0.5)
                                    : scheme.onSurface.withValues(alpha: isDark ? 0.16 : 0.14);
                        final fillColor = hasError
                            ? AppColors.danger.withValues(alpha: isDark ? 0.12 : 0.08)
                            : isCurrent
                                ? primary.withValues(alpha: isDark ? 0.16 : 0.1)
                                : isFilled
                                    ? primary.withValues(alpha: isDark ? 0.1 : 0.07)
                                    : isDark
                                        ? AppColors.darkSurfaceHigh.withValues(alpha: 0.72)
                                        : AppColors.lightSurfaceHigh.withValues(alpha: 0.85);

                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: index < 5 ? 7 : 0),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              height: 56,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: fillColor,
                                border: Border.all(
                                  color: borderColor,
                                  width: isCurrent || hasError ? 1.8 : 1.1,
                                ),
                                boxShadow: isCurrent
                                    ? [
                                        BoxShadow(
                                          color: (hasError ? AppColors.danger : primary)
                                              .withValues(alpha: isDark ? 0.36 : 0.2),
                                          blurRadius: 14,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: isFilled
                                    ? Text(
                                        toPersianDigits(digits[index]),
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                          color: hasError ? AppColors.danger : scheme.onSurface,
                                        ),
                                      )
                                    : isCurrent
                                        ? FadeTransition(
                                            opacity: cursorAnimation,
                                            child: Container(
                                              width: 2.2,
                                              height: 22,
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(2),
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [primary, cyan],
                                                ),
                                              ),
                                            ),
                                          )
                                        : Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: scheme.onSurface.withValues(alpha: 0.2),
                                            ),
                                          ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  Positioned.fill(
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        textSelectionTheme: const TextSelectionThemeData(
                          cursorColor: Colors.transparent,
                          selectionColor: Colors.transparent,
                          selectionHandleColor: Colors.transparent,
                        ),
                      ),
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        keyboardType: TextInputType.number,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        showCursor: false,
                        cursorColor: Colors.transparent,
                        style: const TextStyle(
                          color: Colors.transparent,
                          fontSize: 1,
                          height: 0.01,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
                          LengthLimitingTextInputFormatter(6),
                        ],
                        onChanged: (value) {
                          fieldState.didChange(value);
                          onChanged();
                        },
                        onSubmitted: (_) => onSubmitted(),
                        decoration: const InputDecoration(
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          counterText: '',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (hasError && fieldState.errorText != null) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 15, color: AppColors.danger),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      fieldState.errorText!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ResendCountdownPill extends StatelessWidget {
  const _ResendCountdownPill({
    required this.secondsRemaining,
    required this.totalSeconds,
    required this.loading,
    required this.primary,
    required this.isDark,
    required this.onResend,
  });

  final int secondsRemaining;
  final int totalSeconds;
  final bool loading;
  final Color primary;
  final bool isDark;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (secondsRemaining > 0) {
      final progress = (secondsRemaining / (totalSeconds > 0 ? totalSeconds : 60)).clamp(0.0, 1.0);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: isDark
              ? AppColors.darkSurfaceHigh.withValues(alpha: 0.72)
              : AppColors.lightSurfaceHigh.withValues(alpha: 0.9),
          border: Border.all(
            color: primary.withValues(alpha: isDark ? 0.28 : 0.22),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 2.2,
                color: primary,
                backgroundColor: scheme.onSurface.withValues(alpha: 0.14),
              ),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                'ارسال مجدد کد تا ${toPersianDigits(secondsRemaining.toString())} ثانیه دیگر',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface.withValues(alpha: 0.78),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return PressScale(
      onTap: loading ? null : onResend,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
          border: Border.all(color: primary.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: primary),
              )
            else
              Icon(Icons.refresh_rounded, size: 18, color: primary),
            const SizedBox(width: 7),
            Text(
              'ارسال مجدد کد',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
