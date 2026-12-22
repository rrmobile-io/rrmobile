// The native view behind RRBlock, RRIgnore, RRMask, RRUnmask and RRImageUrl, RRMobileMarkerView in
// JavaScript (src/native/RRMobileMarkerViewNativeComponent.ts).

#import <React/RCTViewComponentView.h>

NS_ASSUME_NONNULL_BEGIN

@interface RRMobileRNMarkerView : RCTViewComponentView

/// The address the image views inside this view are recorded by, or nil.
@property (nonatomic, copy, readonly, nullable) NSString *imageUrl;

@end

NS_ASSUME_NONNULL_END
