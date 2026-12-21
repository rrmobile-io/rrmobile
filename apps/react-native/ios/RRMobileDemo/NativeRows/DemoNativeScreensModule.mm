// Catalog rows PLC-09 and NAV-21: a Turbo Module of the app's own that presents its native
// screens. Each promise settles with how the screen was closed.

#import "NativeRows.h"

#import <RRMobileDemoSpec/RRMobileDemoSpec.h>

@interface DemoNativeScreensModule : NSObject <NativeDemoNativeScreensSpec>
@end

@implementation DemoNativeScreensModule

RCT_EXPORT_MODULE(DemoNativeScreens)

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params
{
  return std::make_shared<facebook::react::NativeDemoNativeScreensSpecJSI>(params);
}

- (void)openSecondScreen:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject
{
  dispatch_async(dispatch_get_main_queue(), ^{
    [DemoNativeScreensPresenter openSecondScreen:^(NSString *closedBy, NSInteger taps) {
      resolve(@{@"closedBy" : closedBy, @"taps" : @(taps)});
    }
        failure:^(NSString *message) {
          reject(@"no_window", message, nil);
        }];
  });
}

- (void)openEmbeddingScreen:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject
{
  dispatch_async(dispatch_get_main_queue(), ^{
    [DemoNativeScreensPresenter openEmbeddingScreen:^(NSString *closedBy, NSInteger taps) {
      resolve(@{@"closedBy" : closedBy, @"taps" : @(taps)});
    }
        failure:^(NSString *message) {
          reject(@"no_window", message, nil);
        }];
  });
}

@end
