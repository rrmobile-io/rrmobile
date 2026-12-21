// The app's own native code for catalog rows PLC-01, PLC-09 and NAV-21: the two classes the
// Objective-C++ files call, which are written in Swift (NativeRows.swift). They are declared here,
// so the .mm files need not import the whole of RRMobileDemo-Swift.h; the @objc names in
// NativeRows.swift must match.

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// PLC-01: a view that draws five circles in draw(_:). A tap moves their colors one place along.
@interface DemoCirclesView : UIView
@property (nonatomic, copy) NSArray<UIColor *> *colors;
/// Called with the number of places the colors have moved, after each tap.
@property (nonatomic, copy, nullable) void (^onShift)(NSInteger shift);
/// Puts the colors back in their first places, for a view Fabric recycles.
- (void)reset;
@end

/// PLC-09 and NAV-21: presents the app's native screens over whatever shows.
@interface DemoNativeScreensPresenter : NSObject
+ (void)openSecondScreen:(void (^)(NSString *closedBy, NSInteger taps))completion
                 failure:(void (^)(NSString *message))failure;
+ (void)openEmbeddingScreen:(void (^)(NSString *closedBy, NSInteger taps))completion
                    failure:(void (^)(NSString *message))failure;
@end

NS_ASSUME_NONNULL_END
