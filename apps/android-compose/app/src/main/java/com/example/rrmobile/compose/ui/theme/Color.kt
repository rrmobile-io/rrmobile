package com.example.rrmobile.compose.ui.theme

import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.ui.graphics.Color

// Near-black ink on warm off-white paper, with one strong accent.
// The accent is the tertiary color; primary stays ink so buttons read as black.

private val Ink = Color(0xFF121212)
private val Paper = Color(0xFFFAF7F2)
private val Accent = Color(0xFFFF4B1F)
private val AccentOnDark = Color(0xFFFF7A52)

val LightColors = lightColorScheme(
    primary = Ink,
    onPrimary = Color(0xFFFFFFFF),
    primaryContainer = Color(0xFFE7E2DA),
    onPrimaryContainer = Ink,
    inversePrimary = Color(0xFFE9E4DC),
    secondary = Color(0xFF5E5A55),
    onSecondary = Color(0xFFFFFFFF),
    secondaryContainer = Color(0xFFECE7DF),
    onSecondaryContainer = Color(0xFF1E1C1A),
    tertiary = Accent,
    onTertiary = Color(0xFFFFFFFF),
    tertiaryContainer = Color(0xFFFFE1D6),
    onTertiaryContainer = Color(0xFF3A0F00),
    background = Paper,
    onBackground = Ink,
    surface = Paper,
    onSurface = Ink,
    surfaceVariant = Color(0xFFECE7DF),
    onSurfaceVariant = Color(0xFF55504A),
    surfaceTint = Ink,
    inverseSurface = Color(0xFF2B2927),
    inverseOnSurface = Color(0xFFF3EFE9),
    error = Color(0xFFB3261E),
    onError = Color(0xFFFFFFFF),
    errorContainer = Color(0xFFF9DEDC),
    onErrorContainer = Color(0xFF410E0B),
    outline = Color(0xFF8A847C),
    outlineVariant = Color(0xFFD6D0C7),
    scrim = Color(0xFF000000),
    surfaceBright = Paper,
    surfaceDim = Color(0xFFDDD7CE),
    surfaceContainerLowest = Color(0xFFFFFFFF),
    surfaceContainerLow = Color(0xFFF5F1EB),
    surfaceContainer = Color(0xFFF0EBE4),
    surfaceContainerHigh = Color(0xFFEAE5DD),
    surfaceContainerHighest = Color(0xFFE4DED5),
)

val DarkColors = darkColorScheme(
    primary = Color(0xFFF3EEE7),
    onPrimary = Color(0xFF1A1917),
    primaryContainer = Color(0xFF34312D),
    onPrimaryContainer = Color(0xFFF3EEE7),
    inversePrimary = Ink,
    secondary = Color(0xFFC9C3BA),
    onSecondary = Color(0xFF2A2825),
    secondaryContainer = Color(0xFF3A3733),
    onSecondaryContainer = Color(0xFFE9E3DA),
    tertiary = AccentOnDark,
    onTertiary = Color(0xFF3A0F00),
    tertiaryContainer = Color(0xFF7A2A10),
    onTertiaryContainer = Color(0xFFFFE1D6),
    background = Color(0xFF0F0E0D),
    onBackground = Color(0xFFEDE8E1),
    surface = Color(0xFF0F0E0D),
    onSurface = Color(0xFFEDE8E1),
    surfaceVariant = Color(0xFF3A3733),
    onSurfaceVariant = Color(0xFFBEB8AF),
    surfaceTint = Color(0xFFF3EEE7),
    inverseSurface = Color(0xFFEDE8E1),
    inverseOnSurface = Color(0xFF2B2927),
    error = Color(0xFFF2B8B5),
    onError = Color(0xFF601410),
    errorContainer = Color(0xFF8C1D18),
    onErrorContainer = Color(0xFFF9DEDC),
    outline = Color(0xFF8C867E),
    outlineVariant = Color(0xFF44403B),
    scrim = Color(0xFF000000),
    surfaceBright = Color(0xFF363330),
    surfaceDim = Color(0xFF0F0E0D),
    surfaceContainerLowest = Color(0xFF0A0908),
    surfaceContainerLow = Color(0xFF171614),
    surfaceContainer = Color(0xFF1C1A18),
    surfaceContainerHigh = Color(0xFF262422),
    surfaceContainerHighest = Color(0xFF312F2C),
)
