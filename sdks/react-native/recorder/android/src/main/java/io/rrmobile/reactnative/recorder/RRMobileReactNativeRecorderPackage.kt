package io.rrmobile.reactnative.recorder

import com.facebook.react.BaseReactPackage
import com.facebook.react.bridge.NativeModule
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.model.ReactModuleInfo
import com.facebook.react.module.model.ReactModuleInfoProvider
import com.facebook.react.uimanager.ViewManager

/** What @rrmobile/react-native-recorder adds to an app: its Turbo Module and the markers' view. Found by autolinking. */
class RRMobileReactNativeRecorderPackage : BaseReactPackage() {
    override fun getModule(name: String, reactContext: ReactApplicationContext): NativeModule? =
        if (name == NativeRRMobileReactNativeRecorderSpec.NAME) RRMobileReactNativeRecorderModule(reactContext) else null

    override fun getReactModuleInfoProvider() = ReactModuleInfoProvider {
        mapOf(
            NativeRRMobileReactNativeRecorderSpec.NAME to ReactModuleInfo(
                NativeRRMobileReactNativeRecorderSpec.NAME,
                RRMobileReactNativeRecorderModule::class.java.name,
                false, // canOverrideExistingModule
                false, // needsEagerInit
                false, // isCxxModule
                true, // isTurboModule
            ),
        )
    }

    override fun createViewManagers(reactContext: ReactApplicationContext): List<ViewManager<*, *>> =
        listOf(RRMobileMarkerViewManager())
}
