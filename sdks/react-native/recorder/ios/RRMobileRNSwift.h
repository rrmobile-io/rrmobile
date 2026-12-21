// The Swift classes of this pod, as Objective-C++ sees them. The header Swift writes imports
// UIKit with @import, which Objective-C++ does without modules, so UIKit is imported first.

#import <UIKit/UIKit.h>

#if __has_include(<RRMobileReactNativeRecorder/RRMobileReactNativeRecorder-Swift.h>)
#import <RRMobileReactNativeRecorder/RRMobileReactNativeRecorder-Swift.h>
#else
#import "RRMobileReactNativeRecorder-Swift.h"
#endif
