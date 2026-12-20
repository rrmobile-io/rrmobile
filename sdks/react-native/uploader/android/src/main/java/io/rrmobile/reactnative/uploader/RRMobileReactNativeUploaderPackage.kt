package io.rrmobile.reactnative.uploader

import com.facebook.react.BaseReactPackage
import com.facebook.react.bridge.NativeModule
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.model.ReactModuleInfo
import com.facebook.react.module.model.ReactModuleInfoProvider

/** What @rrmobile/react-native-uploader adds to an app: its Turbo Module. Found by autolinking. */
class RRMobileReactNativeUploaderPackage : BaseReactPackage() {
    override fun getModule(name: String, reactContext: ReactApplicationContext): NativeModule? =
        if (name == NativeRRMobileReactNativeUploaderSpec.NAME) RRMobileReactNativeUploaderModule(reactContext) else null

    override fun getReactModuleInfoProvider() = ReactModuleInfoProvider {
        mapOf(
            NativeRRMobileReactNativeUploaderSpec.NAME to ReactModuleInfo(
                NativeRRMobileReactNativeUploaderSpec.NAME,
                RRMobileReactNativeUploaderModule::class.java.name,
                false, // canOverrideExistingModule
                false, // needsEagerInit
                false, // isCxxModule
                true, // isTurboModule
            ),
        )
    }
}
