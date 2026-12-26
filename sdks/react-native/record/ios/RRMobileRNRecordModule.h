// The recorder's Turbo Module, RRMobileReactNativeRecord in JavaScript
// (src/native/NativeRRMobileReactNativeRecord.ts). The calls go on to RRMobileRNRecordBridge,
// in Swift, which calls the iOS SDK.

#import <RRMobileReactNativeRecordSpec/RRMobileReactNativeRecordSpec.h>
#import <React/RCTInvalidating.h>

NS_ASSUME_NONNULL_BEGIN

@interface RRMobileRNRecordModule
    : NativeRRMobileReactNativeRecordSpecBase <NativeRRMobileReactNativeRecordSpec, RCTInvalidating>
@end

NS_ASSUME_NONNULL_END
