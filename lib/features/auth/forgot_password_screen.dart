import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  int _step = 0;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  int _secondsRemaining = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();
    setState(() => _secondsRemaining = seconds);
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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('بازیابی رمز عبور')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _StepChip(label: '۱. دریافت کد', active: _step == 0, completed: _step > 0),
                      Expanded(child: Divider(color: scheme.primary.withValues(alpha: _step > 0 ? 0.8 : 0.25))),
                      _StepChip(label: '۲. رمز جدید', active: _step == 1, completed: false),
                    ],
                  ),
                  const SizedBox(height: 28),
                  if (_step == 0)
                    Form(
                      key: _step1Key,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'ایمیل خود را وارد کنید تا کد ۶ رقمی بازیابی رمز عبور ارسال شود.',
                            style: TextStyle(fontSize: 13.5, color: scheme.onSurface.withValues(alpha: 0.7), height: 1.6),
                          ),
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textDirection: TextDirection.ltr,
                            validator: Validators.email,
                            onFieldSubmitted: (_) => _sendCode(),
                            decoration: const InputDecoration(
                              labelText: 'ایمیل',
                              hintText: 'example@mail.com',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                          ),
                          const SizedBox(height: 22),
                          FilledButton(
                            onPressed: _loading ? null : _sendCode,
                            child: _loading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.4),
                                  )
                                : const Text('ارسال کد بازیابی'),
                          ),
                        ],
                      ),
                    )
                  else
                    Form(
                      key: _step2Key,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'کد ارسال‌شده به ${_emailController.text.trim()} و رمز عبور جدید را وارد کنید.',
                            style: TextStyle(fontSize: 13.5, color: scheme.onSurface.withValues(alpha: 0.7), height: 1.6),
                          ),
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _codeController,
                            keyboardType: TextInputType.number,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            maxLength: 6,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 8),
                            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]'))],
                            validator: Validators.otp,
                            decoration: const InputDecoration(
                              labelText: 'کد تأیید ۶ رقمی',
                              counterText: '',
                              hintText: '••••••',
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textDirection: TextDirection.ltr,
                            validator: Validators.password,
                            decoration: InputDecoration(
                              labelText: 'رمز عبور جدید',
                              helperText: 'حداقل ۸ کاراکتر شامل حروف انگلیسی و عدد',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _confirmController,
                            obscureText: _obscureConfirm,
                            textDirection: TextDirection.ltr,
                            validator: Validators.confirmPassword(() => _passwordController.text),
                            onFieldSubmitted: (_) => _confirmReset(),
                            decoration: InputDecoration(
                              labelText: 'تکرار رمز عبور جدید',
                              prefixIcon: const Icon(Icons.lock_reset_rounded),
                              suffixIcon: IconButton(
                                icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          FilledButton(
                            onPressed: _loading ? null : _confirmReset,
                            child: _loading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.4),
                                  )
                                : const Text('ثبت رمز عبور جدید'),
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: _secondsRemaining > 0
                                ? Text(
                                    'ارسال مجدد کد تا ${toPersianDigits(_secondsRemaining.toString())} ثانیه دیگر',
                                    style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.65)),
                                  )
                                : TextButton.icon(
                                    onPressed: _loading ? null : _sendCode,
                                    icon: const Icon(Icons.refresh_rounded, size: 18),
                                    label: const Text('ارسال مجدد کد'),
                                  ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({required this.label, required this.active, required this.completed});

  final String label;
  final bool active;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final highlighted = active || completed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: highlighted ? scheme.primary.withValues(alpha: 0.16) : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlighted ? scheme.primary : scheme.onSurface.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (completed) ...[
            Icon(Icons.check_circle_rounded, size: 16, color: scheme.primary),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
              color: highlighted ? scheme.primary : scheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }
}
