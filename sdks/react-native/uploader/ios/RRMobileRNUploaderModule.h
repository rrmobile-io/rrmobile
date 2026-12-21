// The uploader's Turbo Module, RRMobileReactNativeUploader in JavaScript
// (src/native/NativeRRMobileReactNativeUploader.ts). The calls go on to RRMobileRNUploaderBridge,
// in Swift, which calls the iOS SDK's uploader.

#import <React/RCTInvalidating.h>
#import <RRMobileReactNativeUploaderSpec/RRMobileReactNativeUploaderSpec.h>

NS_ASSUME_NONNULL_BEGIN

@interface RRMobileRNUploaderModule : NativeRRMobileReactNativeUploaderSpecBase <NativeRRMobileReactNativeUploaderSpec, RCTInvalidating>
@end

NS_ASSUME_NONNULL_END
