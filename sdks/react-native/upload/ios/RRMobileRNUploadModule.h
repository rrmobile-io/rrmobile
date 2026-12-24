// The uploader's Turbo Module, RRMobileReactNativeUpload in JavaScript
// (src/native/NativeRRMobileReactNativeUpload.ts). The calls go on to RRMobileRNUploadBridge,
// in Swift, which calls the iOS SDK's uploader.

#import <React/RCTInvalidating.h>
#import <RRMobileReactNativeUploadSpec/RRMobileReactNativeUploadSpec.h>

NS_ASSUME_NONNULL_BEGIN

@interface RRMobileRNUploadModule : NativeRRMobileReactNativeUploadSpecBase <NativeRRMobileReactNativeUploadSpec, RCTInvalidating>
@end

NS_ASSUME_NONNULL_END
