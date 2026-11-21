import 'dart:io';

import 'package:flutter/services.dart';

class DeviceSecurityReport {
  const DeviceSecurityReport({
    required this.isRooted,
    required this.isEmulator,
    required this.rootIndicators,
    required this.emulatorIndicators,
    required this.deviceModel,
    required this.manufacturer,
    required this.androidVersion,
    required this.sdkInt,
    required this.checkedAt,
  });

  final bool isRooted;
  final bool isEmulator;
  final List<String> rootIndicators;
  final List<String> emulatorIndicators;
  final String deviceModel;
  final String manufacturer;
  final String androidVersion;
  final int sdkInt;
  final DateTime checkedAt;

  bool get isSecure => !isRooted && !isEmulator;

  String get summaryLabel {
    if (isRooted && isEmulator) return 'شبیه‌ساز با دسترسی روت شناسایی شد';
    if (isRooted) return 'دسترسی روت (Root) شناسایی شد';
    if (isEmulator) return 'اجرا روی شبیه‌ساز (Emulator) شناسایی شد';
    return 'دستگاه امن و واقعی است';
  }
}

class DeviceSecurityService {
  static const MethodChannel _channel = MethodChannel('com.soundify.app/security');

  static const List<String> _suPaths = [
    '/system/app/Superuser.apk',
    '/sbin/su',
    '/system/bin/su',
    '/system/xbin/su',
    '/data/local/xbin/su',
    '/data/local/bin/su',
    '/system/sd/xbin/su',
    '/system/bin/failsafe/su',
    '/data/local/su',
    '/su/bin/su',
    '/system/xbin/daemonsu',
    '/sbin/.magisk',
    '/data/adb/magisk',
  ];

  Future<DeviceSecurityReport> check() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('checkDeviceSecurity');
      if (result != null) {
        return DeviceSecurityReport(
          isRooted: result['isRooted'] == true,
          isEmulator: result['isEmulator'] == true,
          rootIndicators: _stringList(result['rootIndicators']),
          emulatorIndicators: _stringList(result['emulatorIndicators']),
          deviceModel: (result['deviceModel'] ?? 'نامشخص').toString(),
          manufacturer: (result['manufacturer'] ?? 'نامشخص').toString(),
          androidVersion: (result['androidVersion'] ?? 'نامشخص').toString(),
          sdkInt: (result['sdkInt'] as num?)?.toInt() ?? 0,
          checkedAt: DateTime.now(),
        );
      }
    } catch (_) {
    }
    return _fallbackCheck();
  }

  DeviceSecurityReport _fallbackCheck() {
    final rootHits = <String>[];
    if (Platform.isAndroid) {
      for (final path in _suPaths) {
        if (File(path).existsSync()) {
          rootHits.add(path);
        }
      }
    }
    return DeviceSecurityReport(
      isRooted: rootHits.isNotEmpty,
      isEmulator: false,
      rootIndicators: rootHits,
      emulatorIndicators: const [],
      deviceModel: Platform.operatingSystem,
      manufacturer: Platform.operatingSystemVersion,
      androidVersion: Platform.operatingSystemVersion,
      sdkInt: 0,
      checkedAt: DateTime.now(),
    );
  }

  List<String> _stringList(dynamic value) {
    if (value is List) return value.map((e) => e.toString()).toList();
    return const [];
  }
}
