package com.dingo.sisyphus

import android.os.Build
import android.os.Bundle
import android.view.Surface
import android.view.SurfaceHolder
import android.view.SurfaceView
import android.view.View
import android.view.ViewGroup
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.WeakHashMap
import kotlin.math.abs

/// Asks for the screen's full refresh rate (90 / 120 Hz), as Darkroom and
/// Duel do: left alone, Android often keeps an app at 60. The display mode
/// isn't enough on newer Pixels, whose screens pick a rate from what the
/// surfaces on them ask for (Flutter's asks for nothing), so the surface
/// asks too. Android 15+ may also hold an app back to save power: opted out.
class MainActivity : FlutterActivity() {
    // False when Settings has 60 or 30 fps, or still scenes: then 60 Hz.
    private var fast = true
    private var hz = 0f
    private val asked = WeakHashMap<SurfaceView, Boolean>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        askForRate()
    }

    // Again whenever the app comes back: some phones drop the request.
    override fun onResume() {
        super.onResume()
        askForRate()
    }

    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        askForRate()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sisyphus/display")
            .setMethodCallHandler { call, result ->
                if (call.method != "fast") return@setMethodCallHandler result.notImplemented()
                fast = call.arguments == true
                askForRate()
                result.success(null)
            }
    }

    private fun askForRate() {
        @Suppress("DEPRECATION")
        val screen = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display else windowManager.defaultDisplay)
            ?: return
        val now = screen.mode
        val modes = screen.supportedModes.filter {
            it.physicalWidth == now.physicalWidth && it.physicalHeight == now.physicalHeight
        }
        val pick = (if (fast) modes.maxByOrNull { it.refreshRate } else modes.minByOrNull { abs(it.refreshRate - 60f) })
            ?: return
        hz = pick.refreshRate
        window.attributes = window.attributes.also {
            it.preferredDisplayModeId = pick.modeId
            it.preferredRefreshRate = pick.refreshRate
        }
        if (Build.VERSION.SDK_INT >= 35) window.setFrameRatePowerSavingsBalanced(!fast)
        val root = window.decorView
        root.post { ask(root) }
    }

    private fun ask(v: View) {
        if (Build.VERSION.SDK_INT >= 35) {
            v.requestedFrameRate =
                if (fast) View.REQUESTED_FRAME_RATE_CATEGORY_HIGH else View.REQUESTED_FRAME_RATE_CATEGORY_NORMAL
        }
        if (v is SurfaceView && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            if (asked.put(v, true) == null) {
                // (The surface is made again after the app was away.)
                v.holder.addCallback(object : SurfaceHolder.Callback {
                    override fun surfaceCreated(holder: SurfaceHolder) = askSurface(holder.surface)
                    override fun surfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) =
                        askSurface(holder.surface)
                    override fun surfaceDestroyed(holder: SurfaceHolder) {}
                })
            }
            askSurface(v.holder.surface)
        }
        if (v is ViewGroup) for (i in 0 until v.childCount) ask(v.getChildAt(i))
    }

    private fun askSurface(surface: Surface) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || !surface.isValid || hz <= 0f) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                surface.setFrameRate(hz, Surface.FRAME_RATE_COMPATIBILITY_DEFAULT, Surface.CHANGE_FRAME_RATE_ALWAYS)
            } else {
                surface.setFrameRate(hz, Surface.FRAME_RATE_COMPATIBILITY_DEFAULT)
            }
        } catch (e: Exception) {
            // A surface let go in between.
        }
    }
}
