#import "RRMobileRNRecorderModule.h"

#import <React/RCTBridgeModule.h>

#import "RRMobileRNSwift.h"

@implementation RRMobileRNRecorderModule {
  // Made on the main thread by the first call, and used only there.
  RRMobileRNRecorderBridge *_bridge;
}

RCT_EXPORT_MODULE(RRMobileReactNativeRecorder)

// React Native sets it: the views it mounted, by their React tag. RRWebView names its view by one.
@synthesize viewRegistry_DEPRECATED = _viewRegistry_DEPRECATED;

+ (BOOL)requiresMainQueueSetup
{
  return NO;
}

// Every call is run on the main thread, in the order JavaScript made it
// (specs/platforms/react-native.md, "Recording", rule 2). The SDK starts a recording there.
- (dispatch_queue_t)methodQueue
{
  return dispatch_get_main_queue();
}

// React Native tears the module down with its instance, as on a reload of the JavaScript. What this
// module started stops: recording goes on only when the new JavaScript starts it again.
- (void)invalidate
{
  RRMobileRNRecorderBridge *bridge = _bridge;
  _bridge = nil;
  if (!bridge) {
    return;
  }
  if ([NSThread isMainThread]) {
    [bridge stopAll];
  } else {
    dispatch_async(dispatch_get_main_queue(), ^{
      [bridge stopAll];
    });
  }
}

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params
{
  return std::make_shared<facebook::react::NativeRRMobileReactNativeRecorderSpecJSI>(params);
}

- (RRMobileRNRecorderBridge *)recorderBridge
{
  if (!_bridge) {
    __weak RRMobileRNRecorderModule *weakSelf = self;
    _bridge = [[RRMobileRNRecorderBridge alloc]
        initWithOnEvent:^(NSInteger recording, NSString *json, BOOL isCheckout) {
          [weakSelf emitOnEvent:@{@"recording" : @(recording), @"json" : json, @"isCheckout" : @(isCheckout)}];
        }
        onError:^(NSInteger recording, NSString *message) {
          [weakSelf emitOnError:@{@"recording" : @(recording), @"message" : message}];
        }];
  }
  return _bridge;
}

- (void)record:(NSInteger)recording options:(NSString *)options sendsEvents:(BOOL)sendsEvents
{
  [[self recorderBridge] record:recording options:options sendsEvents:sendsEvents];
}

- (void)stop:(NSInteger)recording
{
  [[self recorderBridge] stop:recording];
}

- (void)setScreenName:(NSString *)name
{
  [[self recorderBridge] setScreenName:name];
}

- (void)addCustomEvent:(NSString *)tag payload:(NSString *)payload
{
  [[self recorderBridge] addCustomEvent:tag payload:payload];
}

- (void)addAnnotation:(NSString *)kind text:(NSString *_Nullable)text
{
  [[self recorderBridge] addAnnotation:kind text:text];
}

- (void)takeFullSnapshot:(BOOL)isCheckout
{
  [[self recorderBridge] takeFullSnapshot:isCheckout];
}

- (void)addPluginEvent:(NSInteger)recording plugin:(NSInteger)plugin payload:(NSString *)payload
{
  [[self recorderBridge] addPluginEvent:recording plugin:plugin payload:payload];
}

- (void)recordWebView:(NSInteger)viewTag
              options:(NSString *)options
              resolve:(RCTPromiseResolveBlock)resolve
               reject:(RCTPromiseRejectBlock)reject
{
  __weak RCTViewRegistry *registry = self.viewRegistry_DEPRECATED;
  NSNumber *tag = @(viewTag);
  [[self recorderBridge]
      recordWebViewIn:^UIView *_Nullable {
        return [registry viewForReactTag:tag];
      }
      options:options
      resolve:^(NSInteger handle) {
        resolve(@(handle));
      }];
}

- (void)stopWebView:(NSInteger)handle
{
  [[self recorderBridge] stopWebView:handle];
}

@end
