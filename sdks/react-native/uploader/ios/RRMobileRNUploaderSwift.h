// The Swift classes of this pod, as Objective-C++ sees them. The header Swift writes imports
// UIKit with @import, which Objective-C++ does without modules, so UIKit is imported first.

#import <UIKit/UIKit.h>

#if __has_include(<RRMobileReactNativeUploader/RRMobileReactNativeUploader-Swift.h>)
#import <RRMobileReactNativeUploader/RRMobileReactNativeUploader-Swift.h>
#else
#import "RRMobileReactNativeUploader-Swift.h"
#endif
