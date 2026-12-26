package io.rrmobile.reactnative.upload

import com.facebook.react.BaseReactPackage
import com.facebook.react.bridge.NativeModule
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.model.ReactModuleInfo
import com.facebook.react.module.model.ReactModuleInfoProvider

/** What @rrmobile/react-native-upload adds to an app: its Turbo Module. Found by autolinking. */
class RRMobileReactNativeUploadPackage : BaseReactPackage() {
    override fun getModule(
        name: String,
        reactContext: ReactApplicationContext,
    ): NativeModule? = if (name == NativeRRMobileReactNativeUploadSpec.NAME) RRMobileReactNativeUploadModule(reactContext) else null

    override fun getReactModuleInfoProvider() =
        ReactModuleInfoProvider {
            mapOf(
                NativeRRMobileReactNativeUploadSpec.NAME to
                    ReactModuleInfo(
                        NativeRRMobileReactNativeUploadSpec.NAME,
                        RRMobileReactNativeUploadModule::class.java.name,
                        false, // canOverrideExistingModule
                        false, // needsEagerInit
                        false, // isCxxModule
                        true, // isTurboModule
                    ),
            )
        }
}
