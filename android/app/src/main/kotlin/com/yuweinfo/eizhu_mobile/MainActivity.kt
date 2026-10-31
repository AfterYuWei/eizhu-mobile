package com.yuweinfo.eizhu_mobile

import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // 原生开启 edge-to-edge。不用 Flutter 引擎的 SystemUiMode.edgeToEdge：
        // 该模式会在运行时把 statusBarColor 强制清成透明，MIUI 随即给透明
        // 状态栏涂 25% 黑蒙层（真机 Redmi K20 Pro 实测）。
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.setDecorFitsSystemWindows(false)
        } else {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = window.decorView.systemUiVisibility or
                View.SYSTEM_UI_FLAG_LAYOUT_STABLE or
                View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
        }
        window.clearFlags(WindowManager.LayoutParams.FLAG_TRANSLUCENT_STATUS)
        window.statusBarColor = getColor(R.color.status_bar)
        window.navigationBarColor = Color.TRANSPARENT
    }
}
