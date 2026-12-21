require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

# The version of the iOS SDK this release pins (specs/platforms/react-native.md, "Name and package",
# rule 1). It is also in android/build.gradle and package.json; a release changes all three.
rrmobile_ios_version = "0.2.0"

Pod::Spec.new do |s|
  s.name         = "RRMobileReactNativeUploader"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = "rrmobile"
  s.platforms    = { :ios => "17.0" }
  s.source       = { :git => "https://github.com/rrmobile-io/rrmobile.git", :tag => "react-native-v#{s.version}" }

  s.source_files = "ios/**/*.{h,m,mm,swift}"
  # The Turbo Module's header imports React Native's C++, and is kept out of the pod's module.
  s.private_header_files = "ios/**/*.h"
  s.swift_version = "5.9"
  s.pod_target_xcconfig = {
    "DEFINES_MODULE" => "YES",
    # Where Xcode puts the Swift packages' modules, and the recorder's pod (see below).
    "SWIFT_INCLUDE_PATHS" => "$(inherited) ${PODS_CONFIGURATION_BUILD_DIR}",
  }

  # The recorder's pod: its options reader and its plugin registry, which this pod reuses. It also
  # brings the iOS SDK's recorder.
  s.dependency "RRMobileReactNativeRecorder"
  install_modules_dependencies(s)

  # The iOS SDK's uploader, a product of the same Swift package as the recorder (specs/platforms/
  # react-native.md, "Name and package", rules 2 and 3). RRMOBILE_IOS_SDK_PATH names the repo's root
  # while the SDK is built here.
  #
  # The product is added to the recorder's pod, not to this one. React Native builds every static pod
  # that uses a Swift package into one shared folder, and two pods with Swift modules there each
  # claim the folder for their module, which fails the build. So only the recorder's pod uses the
  # package, and this pod stays in its own folder and finds the modules in the shared one.
  recorder_pod = Struct.new(:name).new("RRMobileReactNativeRecorder")
  local_sdk = ENV["RRMOBILE_IOS_SDK_PATH"]
  if local_sdk && !local_sdk.empty?
    spm_dependency(recorder_pod,
      url: File.expand_path(local_sdk),
      requirement: {},
      products: ["RRMobileUploader"]
    )
  else
    spm_dependency(recorder_pod,
      url: "https://github.com/rrmobile-io/rrmobile",
      requirement: { kind: "exactVersion", version: rrmobile_ios_version },
      products: ["RRMobileUploader"]
    )
  end
end
