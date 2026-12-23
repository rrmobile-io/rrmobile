package io.rrmobile.demo.kmp.catalog.scrolling

import androidx.compose.runtime.Composable

/**
 * SCR-K01: desktop's scrollbars, one beside a list and one under a row. Only desktop has them;
 * the row shows a notice on the other targets. The desktop one is in ScrollingPlatform.jvm.kt.
 */
@Composable
internal expect fun DesktopScrollbarsDemo()
