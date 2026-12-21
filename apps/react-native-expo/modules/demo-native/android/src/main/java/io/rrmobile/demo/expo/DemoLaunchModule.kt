package io.rrmobile.demo.expo

import expo.modules.kotlin.modules.Module
import expo.modules.kotlin.modules.ModuleDefinition

/**
 * The token of the website's live demo, which reaches the app as the string extra `rrmobileDemo`
 * of its launch intent (src/sdk/DemoMode.ts). Null when the app was not started with one.
 */
class DemoLaunchModule : Module() {
  override fun definition() = ModuleDefinition {
    Name("DemoLaunch")

    Function("token") { appContext.currentActivity?.intent?.getStringExtra(EXTRA) }
  }

  private companion object {
    const val EXTRA = "rrmobileDemo"
  }
}
