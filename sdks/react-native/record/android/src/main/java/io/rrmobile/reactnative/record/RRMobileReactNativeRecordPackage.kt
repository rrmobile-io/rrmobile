package io.rrmobile.reactnative.record

import com.facebook.react.BaseReactPackage
import com.facebook.react.bridge.NativeModule
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.model.ReactModuleInfo
import com.facebook.react.module.model.ReactModuleInfoProvider
import com.facebook.react.uimanager.ViewManager

/** What @rrmobile/react-native-record adds to an app: its Turbo Module and the markers' view. Found by autolinking. */
class RRMobileReactNativeRecordPackage : BaseReactPackage() {
    override fun getModule(
        name: String,
        reactContext: ReactApplicationContext,
    ): NativeModule? = if (name == NativeRRMobileReactNativeRecordSpec.NAME) RRMobileReactNativeRecordModule(reactContext) else null

    override fun getReactModuleInfoProvider() =
        ReactModuleInfoProvider {
            mapOf(
                NativeRRMobileReactNativeRecordSpec.NAME to
                    ReactModuleInfo(
                        NativeRRMobileReactNativeRecordSpec.NAME,
                        RRMobileReactNativeRecordModule::class.java.name,
                        false, // canOverrideExistingModule
                        false, // needsEagerInit
                        false, // isCxxModule
                        true, // isTurboModule
                    ),
            )
        }

    override fun createViewManagers(reactContext: ReactApplicationContext): List<ViewManager<*, *>> = listOf(RRMobileMarkerViewManager())
}
