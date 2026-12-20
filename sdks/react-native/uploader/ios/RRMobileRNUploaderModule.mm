#import "RRMobileRNUploaderModule.h"

#import "RRMobileRNUploaderSwift.h"

@implementation RRMobileRNUploaderModule {
  // Made on the main thread by the first call, and used only there.
  RRMobileRNUploaderBridge *_bridge;
}

RCT_EXPORT_MODULE(RRMobileReactNativeUploader)

+ (BOOL)requiresMainQueueSetup
{
  return NO;
}

// Every call but getRecordingId is run on the main thread, in the order JavaScript made it. The
// uploader is started there. getRecordingId is synchronous and runs on JavaScript's thread.
- (dispatch_queue_t)methodQueue
{
  return dispatch_get_main_queue();
}

// React Native tears the module down with its instance, as on a reload of the JavaScript. What this
// module started stops: recording goes on only when the new JavaScript starts it again.
- (void)invalidate
{
  RRMobileRNUploaderBridge *bridge = _bridge;
  _bridge = nil;
  if (!bridge) {
    return;
  }
  if ([NSThread isMainThread]) {
    [bridge stopStarted];
  } else {
    dispatch_async(dispatch_get_main_queue(), ^{
      [bridge stopStarted];
    });
  }
}

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params
{
  return std::make_shared<facebook::react::NativeRRMobileReactNativeUploaderSpecJSI>(params);
}

- (RRMobileRNUploaderBridge *)uploaderBridge
{
  if (!_bridge) {
    __weak RRMobileRNUploaderModule *weakSelf = self;
    _bridge = [[RRMobileRNUploaderBridge alloc]
        initWithOnEvent:^(NSInteger recording, NSString *json, BOOL isCheckout, double sequenceId) {
          [weakSelf emitOnEvent:@{
            @"recording" : @(recording),
            @"json" : json,
            @"isCheckout" : @(isCheckout),
            @"sequenceId" : @(sequenceId)
          }];
        }
        onError:^(NSInteger recording, NSString *message) {
          [weakSelf emitOnError:@{@"recording" : @(recording), @"message" : message}];
        }];
  }
  return _bridge;
}

- (void)start:(NSInteger)recording options:(NSString *)options sendsEvents:(BOOL)sendsEvents
{
  [[self uploaderBridge] start:recording options:options sendsEvents:sendsEvents];
}

- (void)stop:(BOOL)resetRecordingId
{
  [[self uploaderBridge] stop:resetRecordingId];
}

- (NSString *)getRecordingId
{
  return [RRMobileRNUploaderBridge recordingId];
}

- (void)addCustomEvent:(NSString *)tag payload:(NSString *)payload
{
  [[self uploaderBridge] addCustomEvent:tag payload:payload];
}

- (void)addAnnotation:(NSString *)kind text:(NSString *_Nullable)text
{
  [[self uploaderBridge] addAnnotation:kind text:text];
}

- (void)addMeta:(NSString *)payload
{
  [[self uploaderBridge] addMeta:payload];
}

- (void)addPageviewMeta:(NSString *)payload
{
  [[self uploaderBridge] addPageviewMeta:payload];
}

@end
