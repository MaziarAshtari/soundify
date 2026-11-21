import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlists_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/device_security_service.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _togglingBio = false;

  Future<void> _editProfile() async {
    final user = ref.read(authProvider).user;
    if (user == null) return;
    final nameCtrl = TextEditingController(text: user.displayName ?? '');
    final avatarCtrl = TextEditingController(text: user.avatarUrl ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ویرایش پروفایل'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'نام نمایشی',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: avatarCtrl,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'آدرس تصویر پروفایل (اختیاری)',
                hintText: 'https://...',
                prefixIcon: Icon(Icons.link_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );

    if (saved != true || !mounted) {
      nameCtrl.dispose();
      avatarCtrl.dispose();
      return;
    }

    try {
      await ref.read(authProvider.notifier).updateProfile(
            displayName: nameCtrl.text.trim(),
            avatarUrl: avatarCtrl.text.trim().isEmpty ? null : avatarCtrl.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('پروفایل با موفقیت به‌روزرسانی شد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(e))));
    } finally {
      nameCtrl.dispose();
      avatarCtrl.dispose();
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_togglingBio) return;
    setState(() => _togglingBio = true);
    try {
      String? password;
      if (value && !ref.read(authProvider.notifier).hasCachedPassword) {
        password = await _askPasswordDialog();
        if (password == null || !mounted) return;
      }
      final ok = await ref.read(authProvider.notifier).setBiometricEnabled(value, password: password);
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('امکان فعال‌سازی بیومتریک روی این دستگاه وجود ندارد یا لغو شد')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(value ? 'ورود بیومتریک فعال شد' : 'ورود بیومتریک غیرفعال شد')),
        );
      }
    } finally {
      if (mounted) setState(() => _togglingBio = false);
    }
  }

  Future<String?> _askPasswordDialog() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأیید رمز عبور'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'برای ذخیره امن اطلاعات ورود بیومتریک در حافظه رمزنگاری‌شده، رمز عبور فعلی را وارد کنید.',
              style: TextStyle(fontSize: 13, height: 1.6),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'رمز عبور',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || result.isEmpty) return null;
    return result;
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('خروج از حساب کاربری'),
        content: const Text('آیا مطمئن هستید که می‌خواهید از حساب کاربری خود خارج شوید؟'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 42),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(playerProvider.notifier).stop();
    ref.read(favoritesProvider.notifier).reset();
    ref.read(playlistsProvider.notifier).reset();
    await ref.read(authProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final themeMode = ref.watch(themeModeProvider);
    final security = ref.watch(deviceSecurityProvider);
    final favCount = ref.watch(favoritesProvider.select((s) => s.tracks.length));
    final playlistCount = ref.watch(playlistsProvider.select((s) => s.playlists.length));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('پروفایل و امنیت'),
        actions: [
          IconButton(
            tooltip: 'به‌روزرسانی پروفایل',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () async {
              ref.invalidate(deviceSecurityProvider);
              try {
                await ref.read(authProvider.notifier).refreshProfile();
              } catch (_) {
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: scheme.primary.withValues(alpha: 0.16),
                        backgroundImage: (user?.avatarUrl != null && user!.avatarUrl!.isNotEmpty)
                            ? NetworkImage(user.avatarUrl!)
                            : null,
                        child: (user?.avatarUrl == null || user!.avatarUrl!.isEmpty)
                            ? Text(
                                user?.initial ?? 'S',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    user?.displayLabel ?? 'کاربر ساندیفای',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                if (user?.isVerified == true) ...[
                                  const SizedBox(width: 6),
                                  Icon(Icons.verified_rounded, size: 18, color: scheme.primary),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '@${user?.username ?? ''}',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                            Text(
                              user?.email ?? '',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'ویرایش پروفایل',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: _editProfile,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatPill(
                          icon: Icons.queue_music_rounded,
                          label: 'پلی‌لیست‌ها',
                          value: formatCount(playlistCount),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatPill(
                          icon: Icons.favorite_rounded,
                          label: 'علاقه‌مندی‌ها',
                          value: formatCount(favCount),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const _SectionTitle('ظاهر اپلیکیشن'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('حالت نمایش', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('تاریک'),
                        icon: Icon(Icons.dark_mode_rounded, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('روشن'),
                        icon: Icon(Icons.light_mode_rounded, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('سیستم'),
                        icon: Icon(Icons.brightness_auto_rounded, size: 18),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (selection) {
                      ref.read(themeModeProvider.notifier).setMode(selection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const _SectionTitle('تنظیمات امنیتی و احراز هویت'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  value: auth.biometricEnabled,
                  onChanged: auth.biometricAvailable && !_togglingBio ? _toggleBiometric : null,
                  secondary: Icon(Icons.fingerprint_rounded, color: scheme.primary),
                  title: const Text('ورود بیومتریک (اثر انگشت / چهره)', style: TextStyle(fontSize: 14.5)),
                  subtitle: Text(
                    auth.biometricAvailable
                        ? (auth.biometricEnabled
                            ? 'فعال است؛ قفل برنامه و ورود سریع محافظت می‌شوند'
                            : 'برای ورود سریع و امن با حسگر دستگاه فعال کنید')
                        : 'سخت‌افزار بیومتریک روی این دستگاه در دسترس یا ثبت نشده است',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.enhanced_encryption_rounded, color: scheme.primary),
                  title: const Text('ذخیره‌سازی امن نشست', style: TextStyle(fontSize: 14.5)),
                  subtitle: const Text(
                    'توکن‌ها به صورت رمزنگاری‌شده در حافظه امن نگهداری و خودکار تمدید می‌شوند.',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'ایمن',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.success),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(child: _SectionTitle('بررسی امنیت دستگاه')),
              TextButton.icon(
                onPressed: () => ref.invalidate(deviceSecurityProvider),
                icon: const Icon(Icons.security_update_good_rounded, size: 17),
                label: const Text('بررسی مجدد'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          security.when(
            loading: () => const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
              ),
            ),
            error: (_, _) => const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('خطا در بررسی وضعیت امنیتی دستگاه'),
              ),
            ),
            data: (report) => _DeviceSecurityCard(report: report),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
            ),
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('خروج از حساب کاربری'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.72)),
            ),
          ),
          Text(
            value,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: scheme.primary),
          ),
        ],
      ),
    );
  }
}

class _DeviceSecurityCard extends StatelessWidget {
  const _DeviceSecurityCard({required this.report});

  final DeviceSecurityReport report;

  @override
  Widget build(BuildContext context) {
    final statusColor = report.isSecure ? AppColors.success : AppColors.warning;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    report.isSecure ? Icons.verified_user_rounded : Icons.gpp_maybe_rounded,
                    color: statusColor,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.summaryLabel,
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: statusColor),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${report.manufacturer} ${report.deviceModel} • Android ${report.androidVersion}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.65)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _SecurityStatusRow(
              label: 'بررسی دسترسی روت (Root)',
              isSafe: !report.isRooted,
              safeText: 'روت نشده',
              riskText: 'روت شناسایی شد',
            ),
            const SizedBox(height: 8),
            _SecurityStatusRow(
              label: 'بررسی محیط شبیه‌ساز (Emulator)',
              isSafe: !report.isEmulator,
              safeText: 'دستگاه واقعی',
              riskText: 'شبیه‌ساز شناسایی شد',
            ),
            if (report.rootIndicators.isNotEmpty || report.emulatorIndicators.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'موارد شناسایی‌شده:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scheme.onSurface.withValues(alpha: 0.7)),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ...report.rootIndicators,
                  ...report.emulatorIndicators,
                ].take(6).map((item) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontSize: 11),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SecurityStatusRow extends StatelessWidget {
  const _SecurityStatusRow({
    required this.label,
    required this.isSafe,
    required this.safeText,
    required this.riskText,
  });

  final String label;
  final bool isSafe;
  final String safeText;
  final String riskText;

  @override
  Widget build(BuildContext context) {
    final color = isSafe ? AppColors.success : AppColors.danger;
    return Row(
      children: [
        Icon(isSafe ? Icons.check_circle_rounded : Icons.warning_amber_rounded, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            isSafe ? safeText : riskText,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ],
    );
  }
}
