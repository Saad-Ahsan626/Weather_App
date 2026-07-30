package com.example.weather_app

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "app/launcher_icon"

    // Manifest <activity-alias> names (relative to the package). Exactly one is
    // enabled at a time; the enabled one supplies the home-screen icon. Keep in
    // sync with AndroidManifest.xml and the Dart LauncherIcon enum.
    private val aliases = listOf("IconDefault", "Icon1", "Icon2", "Icon3")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getIcon" -> result.success(currentAlias())
                    "setIcon" -> {
                        val alias = call.argument<String>("alias")
                        if (alias == null || !aliases.contains(alias)) {
                            result.error("bad_alias", "Unknown icon alias: $alias", null)
                        } else {
                            try {
                                applyAlias(alias)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("switch_failed", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Enables [enabledAlias] and disables every other alias, so the launcher
     *  shows exactly one icon. The new alias is enabled first so there is never a
     *  moment with zero launcher components (which would hide the app). */
    private fun applyAlias(enabledAlias: String) {
        val pm = packageManager
        setAliasState(pm, enabledAlias, PackageManager.COMPONENT_ENABLED_STATE_ENABLED)
        for (alias in aliases) {
            if (alias == enabledAlias) continue
            setAliasState(pm, alias, PackageManager.COMPONENT_ENABLED_STATE_DISABLED)
        }
    }

    private fun setAliasState(pm: PackageManager, alias: String, state: Int) {
        pm.setComponentEnabledSetting(
            ComponentName(packageName, "$packageName.$alias"),
            state,
            // Don't kill the app immediately; the OS still relaunches it shortly
            // after to repaint the launcher, but this avoids an abrupt teardown.
            PackageManager.DONT_KILL_APP,
        )
    }

    /** The currently enabled alias, defaulting to IconDefault when none has been
     *  explicitly set yet (the manifest ships IconDefault enabled). */
    private fun currentAlias(): String {
        val pm = packageManager
        for (alias in aliases) {
            val state = pm.getComponentEnabledSetting(
                ComponentName(packageName, "$packageName.$alias"),
            )
            if (state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED) return alias
        }
        return "IconDefault"
    }
}
