import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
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
import '../../widgets/premium_ui.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _togglingBio = false;
  bool _refreshing = false;

  Future<void> _refreshAll() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    ref.invalidate(deviceSecurityProvider);
    try {
      await ref.read(authProvider.notifier).refreshProfile();
    } catch (_) {
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _editProfile() async {
    final user = ref.read(authProvider).user;
    if (user == null) return;
    final nameCtrl = TextEditingController(text: user.displayName ?? '');
    final avatarCtrl = TextEditingController(text: user.avatarUrl ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return AlertDialog(
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  color: scheme.primary.withValues(alpha: 0.16),
                ),
                child: Icon(Icons.edit_rounded, size: 19, color: scheme.primary),
              ),
              const SizedBox(width: 10),
              const Expanded(child: Text('ویرایش پروفایل', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
            ],
          ),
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
        );
      },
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
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return AlertDialog(
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  color: scheme.primary.withValues(alpha: 0.16),
                ),
                child: Icon(Icons.fingerprint_rounded, size: 20, color: scheme.primary),
              ),
              const SizedBox(width: 10),
              const Expanded(child: Text('تأیید رمز عبور', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
            ],
          ),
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
        );
      },
    );
    controller.dispose();
    if (result == null || result.isEmpty) return null;
    return result;
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: AppColors.danger.withValues(alpha: 0.16),
              ),
              child: const Icon(Icons.logout_rounded, size: 19, color: AppColors.danger),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('خروج از حساب کاربری', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        content: const Text('آیا مطمئن هستید که می‌خواهید از حساب کاربری خود خارج شوید؟'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 42),
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Colors.white,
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
    final hasMiniPlayer = ref.watch(playerProvider.select((s) => s.hasTrack));
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final avatarUrl = user?.avatarUrl?.trim() ?? '';
    final bottomPadding = (hasMiniPlayer ? 184.0 : 108.0) + MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: AmbientBackground(
        accentColor: scheme.primary,
        secondaryColor: scheme.secondary,
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPadding),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'پروفایل و امنیت',
                          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, height: 1.2),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'حساب کاربری، ظاهر و پایش امنیتی دستگاه',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurface.withValues(alpha: 0.62),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _FrostedActionIcon(
                    tooltip: 'به‌روزرسانی پروفایل',
                    icon: Icons.refresh_rounded,
                    loading: _refreshing,
                    onTap: _refreshAll,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              GlassCard(
                borderRadius: 24,
                blur: 16,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _GlowingAvatar(
                          avatarUrl: avatarUrl,
                          initial: user?.initial ?? 'S',
                          isVerified: user?.isVerified == true,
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
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                  if (user?.isVerified == true) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: (isDark ? AppColors.success : AppColors.primaryLight)
                                                .withValues(alpha: 0.45),
                                            blurRadius: 10,
                                          ),
                                        ],
                                      ),
                                      child: Icon(
                                        Icons.verified_rounded,
                                        size: 18,
                                        color: isDark ? AppColors.success : AppColors.primaryLight,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if ((user?.username ?? '').isNotEmpty)
                                    _IdentityPill(
                                      text: '@${user!.username}',
                                      accent: scheme.primary,
                                    ),
                                  if ((user?.email ?? '').isNotEmpty)
                                    _IdentityPill(
                                      text: user!.email,
                                      icon: Icons.mail_outline_rounded,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        _FrostedActionIcon(
                          tooltip: 'ویرایش پروفایل',
                          icon: Icons.edit_outlined,
                          size: 40,
                          iconSize: 20,
                          onTap: _editProfile,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Divider(
                      height: 1,
                      color: scheme.onSurface.withValues(alpha: 0.08),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _GlassStatCard(
                            icon: Icons.queue_music_rounded,
                            label: 'پلی‌لیست‌ها',
                            value: formatCount(playlistCount),
                            accentColor: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _GlassStatCard(
                            icon: Icons.favorite_rounded,
                            label: 'علاقه‌مندی‌ها',
                            value: formatCount(favCount),
                            accentColor: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const SectionHeader(
                title: 'ظاهر اپلیکیشن',
                subtitle: 'حالت نمایش دلخواه خود را انتخاب کنید',
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _ThemeOptionCard(
                      mode: ThemeMode.dark,
                      label: 'تاریک',
                      icon: Icons.dark_mode_rounded,
                      selected: themeMode == ThemeMode.dark,
                      onTap: () => ref.read(themeModeProvider.notifier).setMode(ThemeMode.dark),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ThemeOptionCard(
                      mode: ThemeMode.light,
                      label: 'روشن',
                      icon: Icons.light_mode_rounded,
                      selected: themeMode == ThemeMode.light,
                      onTap: () => ref.read(themeModeProvider.notifier).setMode(ThemeMode.light),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ThemeOptionCard(
                      mode: ThemeMode.system,
                      label: 'سیستم',
                      icon: Icons.brightness_auto_rounded,
                      selected: themeMode == ThemeMode.system,
                      onTap: () => ref.read(themeModeProvider.notifier).setMode(ThemeMode.system),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const SectionHeader(
                title: 'امنیت و احراز هویت',
                subtitle: 'قفل بیومتریک و رمزنگاری نشست کاربری',
              ),
              const SizedBox(height: 10),
              GlassCard(
                borderRadius: 22,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: auth.biometricEnabled
                                    ? [
                                        scheme.primary.withValues(alpha: 0.30),
                                        scheme.secondary.withValues(alpha: 0.24),
                                      ]
                                    : [
                                        scheme.primary.withValues(alpha: 0.14),
                                        scheme.primary.withValues(alpha: 0.06),
                                      ],
                              ),
                              border: Border.all(
                                color: auth.biometricEnabled
                                    ? scheme.primary.withValues(alpha: 0.55)
                                    : scheme.primary.withValues(alpha: 0.22),
                              ),
                              boxShadow: auth.biometricEnabled
                                  ? [
                                      BoxShadow(
                                        color: scheme.primary.withValues(alpha: isDark ? 0.34 : 0.20),
                                        blurRadius: 14,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Icon(
                              Icons.fingerprint_rounded,
                              size: 25,
                              color: auth.biometricAvailable
                                  ? scheme.primary
                                  : scheme.onSurface.withValues(alpha: 0.4),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ورود بیومتریک (اثر انگشت / چهره)',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  auth.biometricAvailable
                                      ? (auth.biometricEnabled
                                          ? 'فعال است؛ قفل برنامه و ورود سریع محافظت می‌شوند'
                                          : 'برای ورود سریع و امن با حسگر دستگاه فعال کنید')
                                      : 'سخت‌افزار بیومتریک روی این دستگاه در دسترس یا ثبت نشده است',
                                  style: TextStyle(
                                    fontSize: 11.8,
                                    height: 1.45,
                                    color: scheme.onSurface.withValues(alpha: 0.64),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_togglingBio)
                            const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2.2),
                            )
                          else
                            Switch.adaptive(
                              value: auth.biometricEnabled,
                              onChanged: auth.biometricAvailable && !_togglingBio ? _toggleBiometric : null,
                            ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: scheme.onSurface.withValues(alpha: 0.08),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  (isDark ? AppColors.success : AppColors.primaryLight)
                                      .withValues(alpha: 0.24),
                                  scheme.secondary.withValues(alpha: 0.16),
                                ],
                              ),
                              border: Border.all(
                                color: (isDark ? AppColors.success : AppColors.primaryLight)
                                    .withValues(alpha: 0.36),
                              ),
                            ),
                            child: Icon(
                              Icons.enhanced_encryption_rounded,
                              size: 23,
                              color: isDark ? AppColors.success : AppColors.primaryLight,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'ذخیره‌سازی امن نشست',
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: (isDark ? AppColors.success : AppColors.primaryLight)
                                            .withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: (isDark ? AppColors.success : AppColors.primaryLight)
                                              .withValues(alpha: 0.42),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(
                                            width: 6,
                                            height: 6,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: isDark ? AppColors.success : AppColors.primaryLight,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            'ایمن',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: isDark ? AppColors.success : AppColors.primaryLight,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'توکن‌ها به صورت رمزنگاری‌شده در حافظه امن نگهداری و خودکار تمدید می‌شوند.',
                                  style: TextStyle(
                                    fontSize: 11.8,
                                    height: 1.45,
                                    color: scheme.onSurface.withValues(alpha: 0.64),
                                  ),
                                ),
                                const SizedBox(height: 9),
                                const Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _SecurityFeatureBadge(
                                      label: 'FlutterSecureStorage',
                                      icon: Icons.vpn_key_rounded,
                                      isLtr: true,
                                    ),
                                    _SecurityFeatureBadge(
                                      label: 'تمدید خودکار JWT',
                                      icon: Icons.autorenew_rounded,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SectionHeader(
                title: 'بررسی امنیت دستگاه',
                subtitle: 'تشخیص روت و محیط شبیه‌ساز',
                trailing: PressScale(
                  scale: 0.94,
                  onTap: () => ref.invalidate(deviceSecurityProvider),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: isDark ? 0.16 : 0.10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: scheme.primary.withValues(alpha: 0.36),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.security_update_good_rounded, size: 15, color: scheme.primary),
                        const SizedBox(width: 5),
                        Text(
                          'بررسی مجدد',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              security.when(
                loading: () => GlassCard(
                  borderRadius: 22,
                  padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: scheme.primary),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'در حال پایش امنیتی دستگاه...',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
                error: (_, _) => GlassCard(
                  borderRadius: 22,
                  padding: const EdgeInsets.all(16),
                  borderColor: AppColors.warning.withValues(alpha: 0.4),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppColors.warning),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'خطا در بررسی وضعیت امنیتی دستگاه',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton(
                        onPressed: () => ref.invalidate(deviceSecurityProvider),
                        child: const Text('تلاش مجدد'),
                      ),
                    ],
                  ),
                ),
                data: (report) => _DeviceSecurityDashboard(report: report),
              ),
              const SizedBox(height: 24),
              PressScale(
                scale: 0.97,
                child: GlassCard(
                  onTap: _logout,
                  borderRadius: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  color: scheme.error.withValues(alpha: isDark ? 0.14 : 0.08),
                  borderColor: scheme.error.withValues(alpha: 0.42),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: scheme.error.withValues(alpha: 0.18),
                          border: Border.all(
                            color: scheme.error.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Icon(
                          Icons.logout_rounded,
                          size: 20,
                          color: scheme.error,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'خروج از حساب کاربری',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.error,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_left_rounded,
                        color: scheme.error.withValues(alpha: 0.8),
                      ),
                    ],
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

class _FrostedActionIcon extends StatelessWidget {
  const _FrostedActionIcon({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.size = 42,
    this.iconSize = 21,
    this.loading = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressScale(
      scale: 0.91,
      onTap: loading ? null : onTap,
      child: Tooltip(
        message: tooltip,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.white.withValues(alpha: 0.82),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : AppColors.lightBorder.withValues(alpha: 0.9),
                ),
              ),
              child: Center(
                child: loading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.primary,
                        ),
                      )
                    : Icon(icon, size: iconSize, color: scheme.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowingAvatar extends StatelessWidget {
  const _GlowingAvatar({
    required this.avatarUrl,
    required this.initial,
    required this.isVerified,
  });

  final String avatarUrl;
  final String initial;
  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final fallback = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary.withValues(alpha: isDark ? 0.28 : 0.18),
            scheme.secondary.withValues(alpha: isDark ? 0.28 : 0.16),
          ],
        ),
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : scheme.primary,
          ),
        ),
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 74,
          height: 74,
          padding: const EdgeInsets.all(2.8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.primary,
                const Color(0xFF06D6F2),
                scheme.secondary,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: isDark ? 0.36 : 0.22),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: scheme.secondary.withValues(alpha: isDark ? 0.24 : 0.14),
                blurRadius: 16,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(2.2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            ),
            child: ClipOval(
              child: avatarUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: avatarUrl,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => fallback,
                      errorWidget: (_, _, _) => fallback,
                    )
                  : fallback,
            ),
          ),
        ),
        if (isVerified)
          Positioned(
            bottom: -1,
            left: -1,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? AppColors.success : AppColors.primaryLight,
                border: Border.all(
                  color: isDark ? AppColors.darkBg : Colors.white,
                  width: 2.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? AppColors.success : AppColors.primaryLight)
                        .withValues(alpha: 0.6),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Icon(
                Icons.check_rounded,
                size: 13,
                color: isDark ? const Color(0xFF031C13) : Colors.white,
              ),
            ),
          ),
      ],
    );
  }
}

class _IdentityPill extends StatelessWidget {
  const _IdentityPill({
    required this.text,
    this.icon,
    this.accent,
  });

  final String text;
  final IconData? icon;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = accent;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 210),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: tint != null
              ? tint.withValues(alpha: isDark ? 0.16 : 0.10)
              : scheme.onSurface.withValues(alpha: isDark ? 0.07 : 0.05),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: tint != null
                ? tint.withValues(alpha: 0.34)
                : scheme.onSurface.withValues(alpha: 0.09),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12.5, color: scheme.onSurface.withValues(alpha: 0.58)),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                text,
                textDirection: TextDirection.ltr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: tint != null ? FontWeight.w700 : FontWeight.w500,
                  color: tint ?? scheme.onSurface.withValues(alpha: 0.72),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassStatCard extends StatelessWidget {
  const _GlassStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            accentColor.withValues(alpha: isDark ? 0.18 : 0.11),
            accentColor.withValues(alpha: isDark ? 0.05 : 0.03),
          ],
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: isDark ? 0.30 : 0.22),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: accentColor.withValues(alpha: isDark ? 0.22 : 0.14),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: isDark ? 0.28 : 0.12),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: accentColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurface.withValues(alpha: 0.66),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.mode,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressScale(
      scale: 0.95,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.fromLTRB(9, 9, 9, 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scheme.primary.withValues(alpha: isDark ? 0.20 : 0.12),
                    isDark
                        ? AppColors.darkSurface.withValues(alpha: 0.90)
                        : AppColors.lightSurface.withValues(alpha: 0.96),
                  ],
                )
              : null,
          color: selected
              ? null
              : (isDark
                  ? AppColors.darkSurface.withValues(alpha: 0.72)
                  : AppColors.lightSurface.withValues(alpha: 0.88)),
          border: Border.all(
            color: selected
                ? scheme.primary
                : (isDark
                    ? Colors.white.withValues(alpha: 0.09)
                    : AppColors.lightBorder.withValues(alpha: 0.85)),
            width: selected ? 1.6 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: isDark ? 0.26 : 0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: SizedBox(
                    height: 56,
                    width: double.infinity,
                    child: _ThemeSwatchPreview(mode: mode),
                  ),
                ),
                Positioned(
                  top: 5,
                  left: 5,
                  child: AnimatedScale(
                    scale: selected ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.primary,
                        boxShadow: [
                          BoxShadow(
                            color: scheme.primary.withValues(alpha: 0.6),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: selected
                      ? scheme.primary
                      : scheme.onSurface.withValues(alpha: 0.62),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? scheme.primary
                          : scheme.onSurface.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeSwatchPreview extends StatelessWidget {
  const _ThemeSwatchPreview({required this.mode});

  final ThemeMode mode;

  Widget _miniMock({required bool dark, bool compact = false}) {
    final bg = dark ? const Color(0xFF070A12) : const Color(0xFFF3F6FB);
    final card = dark ? const Color(0xFF141B2D) : Colors.white;
    final line = dark ? const Color(0xFF2D3954) : const Color(0xFFD5DFEC);
    final accent = dark ? AppColors.primaryDark : AppColors.primaryLight;
    final outerPad = compact ? 4.0 : 7.0;
    final avatarSize = compact ? 8.0 : 14.0;
    final topGap = compact ? 3.0 : 5.0;
    final cardPadH = compact ? 3.5 : 6.0;
    final cardGap = compact ? 3.0 : 6.0;
    final dotSize = compact ? 6.0 : 10.0;

    return Container(
      color: bg,
      padding: EdgeInsets.all(outerPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [accent, AppColors.secondaryDark]),
                ),
              ),
              SizedBox(width: topGap),
              Expanded(
                child: Container(
                  height: compact ? 4 : 5,
                  decoration: BoxDecoration(
                    color: line,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Container(
            height: compact ? 18 : 20,
            padding: EdgeInsets.symmetric(horizontal: cardPadH, vertical: 3.5),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(compact ? 5 : 6),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: compact ? 3.5 : 4,
                    decoration: BoxDecoration(
                      color: line,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                SizedBox(width: cardGap),
                Container(
                  width: dotSize,
                  height: dotSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (mode == ThemeMode.dark) {
      return _miniMock(dark: true);
    }
    if (mode == ThemeMode.light) {
      return _miniMock(dark: false);
    }
    return Row(
      children: [
        Expanded(child: _miniMock(dark: true, compact: true)),
        Container(width: 1, color: AppColors.primaryDark.withValues(alpha: 0.45)),
        Expanded(child: _miniMock(dark: false, compact: true)),
      ],
    );
  }
}

class _SecurityFeatureBadge extends StatelessWidget {
  const _SecurityFeatureBadge({
    required this.label,
    required this.icon,
    this.isLtr = false,
  });

  final String label;
  final IconData icon;
  final bool isLtr;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: isDark ? 0.06 : 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: scheme.onSurface.withValues(alpha: 0.09),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: scheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            textDirection: isLtr ? TextDirection.ltr : null,
            style: TextStyle(
              fontSize: 10.8,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceSecurityDashboard extends StatelessWidget {
  const _DeviceSecurityDashboard({required this.report});

  final DeviceSecurityReport report;

  @override
  Widget build(BuildContext context) {
    final isSecure = report.isSecure;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = isSecure
        ? (isDark ? AppColors.success : AppColors.primaryLight)
        : (isDark ? AppColors.warning : const Color(0xFFD97706));
    final indicators = [...report.rootIndicators, ...report.emulatorIndicators];

    return GlassCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      borderColor: statusColor.withValues(alpha: isDark ? 0.34 : 0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  statusColor.withValues(alpha: isDark ? 0.20 : 0.12),
                  statusColor.withValues(alpha: isDark ? 0.05 : 0.03),
                ],
              ),
              border: Border.all(
                color: statusColor.withValues(alpha: 0.32),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: statusColor.withValues(alpha: 0.18),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.55),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withValues(alpha: isDark ? 0.42 : 0.24),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: Icon(
                    isSecure ? Icons.verified_user_rounded : Icons.gpp_maybe_rounded,
                    color: statusColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isSecure ? 'وضعیت امن و تاییدشده' : 'هشدار امنیتی دستگاه',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        report.summaryLabel,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _HardwareBadge(
                icon: Icons.devices_other_rounded,
                label: report.manufacturer,
              ),
              _HardwareBadge(
                icon: Icons.smartphone_rounded,
                label: report.deviceModel,
              ),
              _HardwareBadge(
                icon: Icons.android_rounded,
                label: 'Android ${report.androidVersion}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: scheme.onSurface.withValues(alpha: 0.08),
          ),
          const SizedBox(height: 12),
          _SecurityCheckTile(
            label: 'بررسی دسترسی روت (Root)',
            isSafe: !report.isRooted,
            safeText: 'روت نشده',
            riskText: 'روت شناسایی شد',
          ),
          const SizedBox(height: 8),
          _SecurityCheckTile(
            label: 'بررسی محیط شبیه‌ساز (Emulator)',
            isSafe: !report.isEmulator,
            safeText: 'دستگاه واقعی',
            riskText: 'شبیه‌ساز شناسایی شد',
          ),
          if (indicators.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.radar_rounded, size: 15, color: AppColors.warning),
                const SizedBox(width: 6),
                Text(
                  'موارد شناسایی‌شده:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: indicators.take(6).map((item) {
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: isDark ? 0.16 : 0.11),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.36),
                      ),
                    ),
                    child: Text(
                      item,
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface.withValues(alpha: 0.88),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _HardwareBadge extends StatelessWidget {
  const _HardwareBadge({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final safeText = label.trim().isEmpty ? 'نامشخص' : label.trim();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: scheme.onSurface.withValues(alpha: isDark ? 0.06 : 0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: scheme.onSurface.withValues(alpha: 0.09),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: scheme.primary),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                safeText,
                textDirection: TextDirection.ltr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.2,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface.withValues(alpha: 0.78),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecurityCheckTile extends StatelessWidget {
  const _SecurityCheckTile({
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
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isSafe
        ? (isDark ? AppColors.success : AppColors.primaryLight)
        : scheme.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: isDark ? 0.04 : 0.03),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isSafe ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
            size: 19,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.8, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: color.withValues(alpha: 0.32),
              ),
            ),
            child: Text(
              isSafe ? safeText : riskText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
