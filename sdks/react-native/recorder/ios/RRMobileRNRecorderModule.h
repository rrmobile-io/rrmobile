// The recorder's Turbo Module, RRMobileReactNativeRecorder in JavaScript
// (src/native/NativeRRMobileReactNativeRecorder.ts). The calls go on to RRMobileRNRecorderBridge,
// in Swift, which calls the iOS SDK.

#import <React/RCTInvalidating.h>
#import <RRMobileReactNativeRecorderSpec/RRMobileReactNativeRecorderSpec.h>

NS_ASSUME_NONNULL_BEGIN

@interface RRMobileRNRecorderModule : NativeRRMobileReactNativeRecorderSpecBase <NativeRRMobileReactNativeRecorderSpec, RCTInvalidating>
@end

NS_ASSUME_NONNULL_END
