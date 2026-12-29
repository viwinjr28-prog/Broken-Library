package com.applock.pro

import android.content.Context
import android.os.Build
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext

data class Palette(
    val id: String,
    val name: String,
    val primary: Long,
    val secondary: Long,
    val background: Long,
    val surface: Long
)

val palettes = listOf(
    Palette("nord", "Nord", 0xFF88C0D0, 0xFF81A1C1, 0xFF2E3440, 0xFF3B4252),
    Palette("dracula", "Dracula", 0xFFBD93F9, 0xFFFF79C6, 0xFF282A36, 0xFF44475A),
    Palette("catppuccin", "Catppuccin", 0xFFCBA6F7, 0xFF89B4FA, 0xFF1E1E2E, 0xFF313244),
    Palette("gruvbox", "Gruvbox", 0xFFFABD2F, 0xFFFE8019, 0xFF282828, 0xFF3C3836),
    Palette("tokyonight", "Tokyo Night", 0xFF7AA2F7, 0xFFBB9AF7, 0xFF1A1B26, 0xFF24283B),
    Palette("rosepine", "Rose Pine", 0xFFEBBCBA, 0xFFC4A7E7, 0xFF191724, 0xFF1F1D2E),
    Palette("emerald", "Emerald", 0xFF10B981, 0xFF34D399, 0xFF0B1310, 0xFF13221C),
    Palette("cyan", "Cyan", 0xFF06B6D4, 0xFF22D3EE, 0xFF071418, 0xFF0E2229),
    Palette("mono", "Monochrome", 0xFFFFFFFF, 0xFFAAAAAA, 0xFF0D0D0D, 0xFF1A1A1A),
    Palette("m3pink", "M3 Default", 0xFFD0BCFF, 0xFFCCC2DC, 0xFF1C1B1F, 0xFF2B2930)
)

@Composable
fun AppLockTheme(content: @Composable () -> Unit) {
    val ctx = LocalContext.current
    val id = Prefs.getPalette(ctx)
    val amoled = Prefs.isAmoled(ctx)

    val p = palettes.find { it.id == id } ?: palettes.first()
    val accent = if (id == "custom") Color(Prefs.getCustomAccent(ctx)) else Color(p.primary)
    val bg = if (amoled) Color.Black else Color(p.background)
    val surf = if (amoled) Color(0xFF0A0A0A) else Color(p.surface)

    val scheme = darkColorScheme(
        primary = accent,
        secondary = Color(p.secondary),
        background = bg,
        surface = surf,
        onPrimary = Color.Black,
        onBackground = Color.White,
        onSurface = Color.White
    )

    MaterialTheme(colorScheme = scheme, content = content)
}
