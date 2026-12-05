package com.soundify.soundify

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceFragmentActivity() {
    companion object {
        private const val CHANNEL = "com.soundify.app/security"
        private const val NOTIFICATION_PERMISSION_REQUEST = 1004
    }

    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        registerSecurityChannel(flutterEngine)
    }

    private fun registerSecurityChannel(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkDeviceSecurity" -> result.success(inspectDeviceSecurity())
                "requestNotificationPermission" -> requestNotificationPermissionIfNeeded(result)
                else -> result.notImplemented()
            }
        }
    }

    private fun requestNotificationPermissionIfNeeded(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(true)
            return
        }
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            result.success(true)
            return
        }
        pendingPermissionResult?.success(false)
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            NOTIFICATION_PERMISSION_REQUEST
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == NOTIFICATION_PERMISSION_REQUEST) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun inspectDeviceSecurity(): Map<String, Any> {
        val rootIndicators = detectRootIndicators()
        val emulatorIndicators = detectEmulatorIndicators()

        return mapOf(
            "isRooted" to rootIndicators.isNotEmpty(),
            "isEmulator" to emulatorIndicators.isNotEmpty(),
            "rootIndicators" to rootIndicators,
            "emulatorIndicators" to emulatorIndicators,
            "deviceModel" to (Build.MODEL ?: "Unknown"),
            "manufacturer" to (Build.MANUFACTURER ?: "Unknown"),
            "androidVersion" to (Build.VERSION.RELEASE ?: "Unknown"),
            "sdkInt" to Build.VERSION.SDK_INT
        )
    }

    private fun detectRootIndicators(): List<String> {
        val findings = mutableListOf<String>()
        val tags = Build.TAGS
        if (tags != null && tags.contains("test-keys")) {
            findings.add("build_tags:test-keys")
        }

        val suPaths = listOf(
            "/system/app/Superuser.apk",
            "/sbin/su",
            "/system/bin/su",
            "/system/xbin/su",
            "/data/local/xbin/su",
            "/data/local/bin/su",
            "/system/sd/xbin/su",
            "/system/bin/failsafe/su",
            "/data/local/su",
            "/su/bin/su",
            "/system/xbin/daemonsu",
            "/sbin/.magisk",
            "/data/adb/magisk"
        )
        for (path in suPaths) {
            if (File(path).exists()) {
                findings.add("binary:$path")
            }
        }

        val rootPackages = listOf(
            "com.topjohnwu.magisk",
            "eu.chainfire.supersu",
            "com.koushikdutta.superuser",
            "com.noshufou.android.su",
            "com.thirdparty.superuser",
            "me.phh.superuser",
            "io.github.vvb2060.magisk"
        )
        for (pkg in rootPackages) {
            try {
                packageManager.getPackageInfo(pkg, 0)
                findings.add("package:$pkg")
            } catch (_: Exception) {
            }
        }

        try {
            val process = Runtime.getRuntime().exec(arrayOf("/system/xbin/which", "su"))
            val output = process.inputStream.bufferedReader().readLine()
            process.destroy()
            if (!output.isNullOrBlank()) {
                findings.add("which_su:$output")
            }
        } catch (_: Exception) {
        }

        return findings
    }

    private fun detectEmulatorIndicators(): List<String> {
        val findings = mutableListOf<String>()
        val fingerprint = Build.FINGERPRINT.lowercase()
        val model = Build.MODEL.lowercase()
        val manufacturer = Build.MANUFACTURER.lowercase()
        val brand = Build.BRAND.lowercase()
        val device = Build.DEVICE.lowercase()
        val product = Build.PRODUCT.lowercase()
        val hardware = Build.HARDWARE.lowercase()

        if (fingerprint.startsWith("generic") ||
            fingerprint.startsWith("unknown") ||
            fingerprint.contains("emulator") ||
            fingerprint.contains("sdk_gphone") ||
            fingerprint.contains("vbox")
        ) {
            findings.add("fingerprint:${Build.FINGERPRINT}")
        }

        if (model.contains("google_sdk") ||
            model.contains("emulator") ||
            model.contains("android sdk built for x86") ||
            model.contains("droid4x")
        ) {
            findings.add("model:${Build.MODEL}")
        }

        if (manufacturer.contains("genymotion") ||
            manufacturer.contains("unknown")
        ) {
            findings.add("manufacturer:${Build.MANUFACTURER}")
        }

        if (brand.startsWith("generic") && device.startsWith("generic")) {
            findings.add("brand_device:${Build.BRAND}/${Build.DEVICE}")
        }

        if (product.contains("sdk") ||
            product.contains("emulator") ||
            product.contains("simulator") ||
            product.contains("vbox86p")
        ) {
            findings.add("product:${Build.PRODUCT}")
        }

        if (hardware.contains("goldfish") ||
            hardware.contains("ranchu") ||
            hardware.contains("vbox86")
        ) {
            findings.add("hardware:${Build.HARDWARE}")
        }

        val qemuFiles = listOf(
            "/dev/socket/qemud",
            "/dev/qemu_pipe",
            "/system/lib/libc_malloc_debug_qemu.so",
            "/sys/qemu_trace"
        )
        for (path in qemuFiles) {
            if (File(path).exists()) {
                findings.add("qemu:$path")
            }
        }

        return findings
    }
}
