package com.applock.pro

object Session {
    private var pkg: String = ""
    private var time: Long = 0L

    fun unlock(packageName: String) {
        pkg = packageName
        time = System.currentTimeMillis()
    }

    fun isUnlocked(packageName: String): Boolean =
        packageName == pkg && (System.currentTimeMillis() - time) < 5 * 60 * 1000
}
