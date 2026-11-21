import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/soundify_logo.dart';

class BiometricLockScreen extends ConsumerStatefulWidget {
  const BiometricLockScreen({super.key});

  @override
  ConsumerState<BiometricLockScreen> createState() => _BiometricLockScreenState();
}

class _BiometricLockScreenState extends ConsumerState<BiometricLockScreen> {
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
  }

  Future<void> _authenticate() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      await ref.read(authProvider.notifier).unlockWithBiometric();
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SoundifyLogo(size: 76),
                  const SizedBox(height: 24),
                  Text(
                    user != null ? 'سلام، ${user.displayLabel}' : 'ورود بیومتریک',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'برای باز کردن قفل ساندیفای از حسگر اثر انگشت یا تشخیص چهره استفاده کنید.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, color: scheme.onSurface.withValues(alpha: 0.7), height: 1.6),
                  ),
                  const SizedBox(height: 36),
                  FilledButton.icon(
                    onPressed: _checking ? null : _authenticate,
                    icon: _checking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.fingerprint_rounded, size: 24),
                    label: const Text('تأیید هویت بیومتریک'),
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: _checking ? null : () => ref.read(authProvider.notifier).logout(),
                    child: const Text('ورود با ایمیل و رمز عبور'),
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
