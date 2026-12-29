package com.applock.pro

import android.content.Context
import android.content.SharedPreferences
import java.security.MessageDigest

object Prefs {
    private fun sp(c: Context): SharedPreferences =
        c.getSharedPreferences("applock_pro", Context.MODE_PRIVATE)

    fun setPin(c: Context, pin: String) {
        sp(c).edit().putString("pin", hash(pin)).apply()
    }

    fun hasPin(c: Context): Boolean = sp(c).contains("pin")

    fun checkPin(c: Context, pin: String): Boolean =
        hash(pin) == sp(c).getString("pin", "")

    fun setPalette(c: Context, id: String) {
        sp(c).edit().putString("palette", id).apply()
    }

    fun getPalette(c: Context): String =
        sp(c).getString("palette", "nord") ?: "nord"

    fun setAmoled(c: Context, on: Boolean) {
        sp(c).edit().putBoolean("amoled", on).apply()
    }

    fun isAmoled(c: Context): Boolean = sp(c).getBoolean("amoled", true)

    fun setCustomAccent(c: Context, color: Long) {
        sp(c).edit().putLong("accent", color).apply()
    }

    fun getCustomAccent(c: Context): Long =
        sp(c).getLong("accent", 0xFF7C4DFF)

    fun setLockAll(c: Context, on: Boolean) {
        sp(c).edit().putBoolean("lock_all", on).apply()
    }

    fun isLockAll(c: Context): Boolean = sp(c).getBoolean("lock_all", true)

    private fun hash(s: String): String {
        val d = MessageDigest.getInstance("SHA-256").digest(s.toByteArray())
        return d.joinToString("") { "%02x".format(it) }
    }
}
