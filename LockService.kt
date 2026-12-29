package com.applock.pro

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.view.accessibility.AccessibilityEvent

class LockService : AccessibilityService() {

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return

        if (pkg == packageName) return
        if (pkg == "com.android.systemui") return
        if (pkg.contains("launcher") || pkg.contains("home")) return
        if (!Prefs.hasPin(this)) return
        if (!Prefs.isLockAll(this)) return
        if (Session.isUnlocked(pkg)) return

        val i = Intent(this, LockActivity::class.java).apply {
            putExtra("pkg", pkg)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        startActivity(i)
    }

    override fun onInterrupt() {}
}
