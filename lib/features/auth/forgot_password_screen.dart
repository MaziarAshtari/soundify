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

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _codeController = TextEditingController();
  final _codeFocusNode = FocusNode();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  late final AnimationController _cursorController;

  int _step = 0;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  int _secondsRemaining = 0;
  int _countdownTotal = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
    _cursorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..repeat(reverse: true);
    _codeFocusNode.addListener(_onCodeFocusChange);
  }

  void _onCodeFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeFocusNode.removeListener(_onCodeFocusChange);
    _codeFocusNode.dispose();
    _cursorController.dispose();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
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

  Future<void> _sendCode() async {
    if (_step == 0 && !(_step1Key.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final delivery = await ref.read(authProvider.notifier).requestPasswordReset(_emailController.text.trim());
      if (!mounted) return;
      setState(() => _step = 1);
      _startCountdown(delivery.resendAfter);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('کد بازیابی رمز عبور به ایمیل شما ارسال شد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmReset() async {
    if (!(_step2Key.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).confirmPasswordReset(
            email: _emailController.text.trim(),
            code: normalizeDigits(_codeController.text.trim()),
            newPassword: _passwordController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رمز عبور با موفقیت تغییر کرد. اکنون وارد شوید.')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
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
        accentColor: _step == 0 ? secondary : primary,
        secondaryColor: _step == 0 ? cyan : secondary,
        intensity: isDark ? 1.08 : 0.85,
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
                        'بازیابی رمز عبور',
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
                          _AnimatedStepProgressBar(
                            step: _step,
                            primary: primary,
                            cyan: cyan,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 22),
                          GlassCard(
                            borderRadius: 24,
                            blur: 16,
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                            borderColor: primary.withValues(alpha: isDark ? 0.24 : 0.18),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: _step == 0
                                  ? Form(
                                      key: _step1Key,
                                      child: Column(
                                        key: const ValueKey<String>('reset_step_1'),
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Center(
                                            child: Container(
                                              width: 64,
                                              height: 64,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                gradient: LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [secondary, cyan],
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: secondary.withValues(
                                                      alpha: isDark ? 0.42 : 0.25,
                                                    ),
                                                    blurRadius: 18,
                                                    offset: const Offset(0, 6),
                                                  ),
                                                ],
                                              ),
                                              child: const Icon(
                                                Icons.lock_reset_rounded,
                                                size: 32,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'ایمیل خود را وارد کنید تا کد ۶ رقمی بازیابی رمز عبور ارسال شود.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              color: scheme.onSurface.withValues(alpha: 0.72),
                                              height: 1.65,
                                            ),
                                          ),
                                          const SizedBox(height: 20),
                                          TextFormField(
                                            controller: _emailController,
                                            keyboardType: TextInputType.emailAddress,
                                            textDirection: TextDirection.ltr,
                                            textInputAction: TextInputAction.done,
                                            validator: Validators.email,
                                            onFieldSubmitted: (_) => _sendCode(),
                                            decoration: const InputDecoration(
                                              labelText: 'ایمیل',
                                              hintText: 'example@mail.com',
                                              prefixIcon: Icon(Icons.email_outlined),
                                            ),
                                          ),
                                          const SizedBox(height: 22),
                                          GradientButton(
                                            onPressed: _loading ? null : _sendCode,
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
                                                    'ارسال کد بازیابی',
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
                                      key: _step2Key,
                                      child: Column(
                                        key: const ValueKey<String>('reset_step_2'),
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Text(
                                            'کد ارسال‌شده به ${_emailController.text.trim()} و رمز عبور جدید را وارد کنید.',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              color: scheme.onSurface.withValues(alpha: 0.72),
                                              height: 1.65,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'کد تأیید ۶ رقمی',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: scheme.onSurface.withValues(alpha: 0.7),
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          _ResetCodeCellsField(
                                            controller: _codeController,
                                            focusNode: _codeFocusNode,
                                            cursorAnimation: _cursorController,
                                            primary: primary,
                                            cyan: cyan,
                                            isDark: isDark,
                                            onChanged: () => setState(() {}),
                                          ),
                                          const SizedBox(height: 16),
                                          TextFormField(
                                            controller: _passwordController,
                                            obscureText: _obscurePassword,
                                            textDirection: TextDirection.ltr,
                                            textInputAction: TextInputAction.next,
                                            validator: Validators.password,
                                            decoration: InputDecoration(
                                              labelText: 'رمز عبور جدید',
                                              helperText: 'حداقل ۸ کاراکتر شامل حروف انگلیسی و عدد',
                                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                                              suffixIcon: IconButton(
                                                icon: Icon(
                                                  _obscurePassword
                                                      ? Icons.visibility_outlined
                                                      : Icons.visibility_off_outlined,
                                                ),
                                                onPressed: () => setState(
                                                  () => _obscurePassword = !_obscurePassword,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          TextFormField(
                                            controller: _confirmController,
                                            obscureText: _obscureConfirm,
                                            textDirection: TextDirection.ltr,
                                            textInputAction: TextInputAction.done,
                                            validator: Validators.confirmPassword(
                                              () => _passwordController.text,
                                            ),
                                            onFieldSubmitted: (_) => _confirmReset(),
                                            decoration: InputDecoration(
                                              labelText: 'تکرار رمز عبور جدید',
                                              prefixIcon: const Icon(Icons.lock_reset_rounded),
                                              suffixIcon: IconButton(
                                                icon: Icon(
                                                  _obscureConfirm
                                                      ? Icons.visibility_outlined
                                                      : Icons.visibility_off_outlined,
                                                ),
                                                onPressed: () => setState(
                                                  () => _obscureConfirm = !_obscureConfirm,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 22),
                                          GradientButton(
                                            onPressed: _loading ? null : _confirmReset,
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
                                                    'ثبت رمز عبور جدید',
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                          ),
                                          const SizedBox(height: 16),
                                          Center(
                                            child: _ResetCountdownBadge(
                                              secondsRemaining: _secondsRemaining,
                                              totalSeconds: _countdownTotal,
                                              loading: _loading,
                                              primary: primary,
                                              isDark: isDark,
                                              onResend: _sendCode,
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

class _AnimatedStepProgressBar extends StatelessWidget {
  const _AnimatedStepProgressBar({
    required this.step,
    required this.primary,
    required this.cyan,
    required this.isDark,
  });

  final int step;
  final Color primary;
  final Color cyan;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        _StepChip(
          label: '۱. دریافت کد',
          active: step == 0,
          completed: step > 0,
          primary: primary,
          isDark: isDark,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final trackWidth = constraints.maxWidth;
                return SizedBox(
                  height: 6,
                  child: Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: [
                      Container(
                        width: trackWidth,
                        height: 4,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: scheme.onSurface.withValues(alpha: isDark ? 0.14 : 0.12),
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        width: step > 0 ? trackWidth : trackWidth * 0.25,
                        height: 4,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          gradient: LinearGradient(colors: [primary, cyan]),
                          boxShadow: [
                            BoxShadow(
                              color: primary.withValues(alpha: step > 0 ? 0.65 : 0.3),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        _StepChip(
          label: '۲. رمز جدید',
          active: step == 1,
          completed: false,
          primary: primary,
          isDark: isDark,
        ),
      ],
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({
    required this.label,
    required this.active,
    required this.completed,
    required this.primary,
    required this.isDark,
  });

  final String label;
  final bool active;
  final bool completed;
  final Color primary;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final highlighted = active || completed;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: highlighted
            ? primary.withValues(alpha: isDark ? 0.2 : 0.14)
            : isDark
                ? AppColors.darkSurfaceHigh.withValues(alpha: 0.6)
                : AppColors.lightSurface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlighted
              ? primary.withValues(alpha: 0.75)
              : scheme.onSurface.withValues(alpha: 0.16),
          width: highlighted ? 1.3 : 1,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: primary.withValues(alpha: isDark ? 0.3 : 0.16),
                  blurRadius: 12,
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (completed) ...[
            Icon(Icons.check_circle_rounded, size: 15, color: primary),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
              color: highlighted ? primary : scheme.onSurface.withValues(alpha: 0.62),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResetCodeCellsField extends StatelessWidget {
  const _ResetCodeCellsField({
    required this.controller,
    required this.focusNode,
    required this.cursorAnimation,
    required this.primary,
    required this.cyan,
    required this.isDark,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final Animation<double> cursorAnimation;
  final Color primary;
  final Color cyan;
  final bool isDark;
  final VoidCallback onChanged;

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
              height: 54,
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
                                    ? primary.withValues(alpha: isDark ? 0.58 : 0.48)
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
                            padding: EdgeInsets.only(right: index < 5 ? 6 : 0),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              height: 52,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(13),
                                color: fillColor,
                                border: Border.all(
                                  color: borderColor,
                                  width: isCurrent || hasError ? 1.7 : 1.1,
                                ),
                                boxShadow: isCurrent
                                    ? [
                                        BoxShadow(
                                          color: (hasError ? AppColors.danger : primary)
                                              .withValues(alpha: isDark ? 0.34 : 0.18),
                                          blurRadius: 12,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: isFilled
                                    ? Text(
                                        toPersianDigits(digits[index]),
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: hasError ? AppColors.danger : scheme.onSurface,
                                        ),
                                      )
                                    : isCurrent
                                        ? FadeTransition(
                                            opacity: cursorAnimation,
                                            child: Container(
                                              width: 2,
                                              height: 20,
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
                                            width: 5,
                                            height: 5,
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
                        textInputAction: TextInputAction.next,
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
              const SizedBox(height: 8),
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

class _ResetCountdownBadge extends StatelessWidget {
  const _ResetCountdownBadge({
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
