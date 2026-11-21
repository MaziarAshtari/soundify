import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';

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

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _codeController = TextEditingController();

  late bool _codeSent;
  bool _sending = false;
  bool _verifying = false;
  int _secondsRemaining = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
    _codeSent = widget.codeAlreadySent;
    if (_codeSent) {
      _startCountdown(60);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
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
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('تأیید با کد یک‌بار مصرف')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.primary.withValues(alpha: 0.14),
                      ),
                      child: Icon(Icons.mark_email_read_rounded, size: 38, color: scheme.primary),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _codeSent ? 'کد تأیید را وارد کنید' : 'دریافت کد تأیید ایمیل',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _codeSent
                        ? 'کد ۶ رقمی ارسال‌شده به ${_emailController.text.trim()} را وارد نمایید.'
                        : 'ایمیل حساب خود را وارد کنید تا کد ۶ رقمی یک‌بار مصرف برای شما ارسال شود.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, color: scheme.onSurface.withValues(alpha: 0.7), height: 1.6),
                  ),
                  const SizedBox(height: 28),
                  if (!_codeSent)
                    Form(
                      key: _emailFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textDirection: TextDirection.ltr,
                            validator: Validators.email,
                            decoration: const InputDecoration(
                              labelText: 'ایمیل',
                              hintText: 'example@mail.com',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: _sending ? null : _requestCode,
                            child: _sending
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.4),
                                  )
                                : const Text('ارسال کد تأیید'),
                          ),
                        ],
                      ),
                    )
                  else
                    Form(
                      key: _otpFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _codeController,
                            keyboardType: TextInputType.number,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            maxLength: 6,
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 10),
                            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]'))],
                            validator: Validators.otp,
                            onFieldSubmitted: (_) => _verify(),
                            decoration: const InputDecoration(
                              labelText: 'کد ۶ رقمی',
                              counterText: '',
                              hintText: '••••••',
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: _verifying ? null : _verify,
                            child: _verifying
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.4),
                                  )
                                : const Text('تأیید کد'),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_secondsRemaining > 0)
                                Text(
                                  'ارسال مجدد کد تا ${toPersianDigits(_secondsRemaining.toString())} ثانیه دیگر',
                                  style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.65)),
                                )
                              else
                                TextButton.icon(
                                  onPressed: _sending ? null : _requestCode,
                                  icon: _sending
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.refresh_rounded, size: 18),
                                  label: const Text('ارسال مجدد کد'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              _timer?.cancel();
                              setState(() {
                                _codeSent = false;
                                _secondsRemaining = 0;
                                _codeController.clear();
                              });
                            },
                            child: const Text('تغییر آدرس ایمیل'),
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
