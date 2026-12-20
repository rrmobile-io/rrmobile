package io.rrmobile.demo.reactnative.nativerows

import com.facebook.react.BaseReactPackage
import com.facebook.react.bridge.NativeModule
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.model.ReactModuleInfo
import com.facebook.react.module.model.ReactModuleInfoProvider
import com.facebook.react.uimanager.ViewManager
import io.rrmobile.demo.reactnative.specs.NativeDemoNativeScreensSpec

/**
 * The app's own native code for catalog rows PLC-01, PLC-09 and NAV-21: two view managers and a
 * Turbo Module. MainApplication adds it, since autolinking finds only libraries.
 */
class DemoNativePackage : BaseReactPackage() {
  override fun getModule(name: String, reactContext: ReactApplicationContext): NativeModule? =
      if (name == NativeDemoNativeScreensSpec.NAME) DemoNativeScreensModule(reactContext) else null

  override fun getReactModuleInfoProvider(): ReactModuleInfoProvider = ReactModuleInfoProvider {
    mapOf(
        NativeDemoNativeScreensSpec.NAME to
            ReactModuleInfo(
                name = NativeDemoNativeScreensSpec.NAME,
                className = DemoNativeScreensModule::class.java.name,
                canOverrideExistingModule = false,
                needsEagerInit = false,
                isCxxModule = false,
                isTurboModule = true,
            ),
    )
  }

  override fun createViewManagers(
      reactContext: ReactApplicationContext,
  ): List<ViewManager<in Nothing, in Nothing>> =
      listOf(DemoNativeLabelManager(), DemoNativeCirclesManager())
}
