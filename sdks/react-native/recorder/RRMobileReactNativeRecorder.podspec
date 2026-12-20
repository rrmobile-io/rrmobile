require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

# The version of the iOS SDK this release pins (specs/platforms/react-native.md, "Name and package",
# rule 1). It is also in android/build.gradle and package.json; a release changes all three.
rrmobile_ios_version = "0.2.0"

Pod::Spec.new do |s|
  s.name         = "RRMobileReactNativeRecorder"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = "rrmobile"
  s.platforms    = { :ios => "17.0" }
  s.source       = { :git => "https://github.com/rrmobile-io/rrmobile.git", :tag => "react-native-v#{s.version}" }

  s.source_files = "ios/**/*.{h,m,mm,swift}"
  # The headers are the Turbo Module's and the view's, which import React Native's C++. Kept out of
  # the pod's module, so that Swift, here and in the uploader's pod, can import the module.
  s.private_header_files = "ios/**/*.h"
  s.swift_version = "5.9"
  s.pod_target_xcconfig = { "DEFINES_MODULE" => "YES" }

  install_modules_dependencies(s)

  # React Native builds a static pod that uses a Swift package into the shared products folder, not
  # into a folder of its own, and points the app at its module map there. The pods that depend on
  # this one, as the uploader's does, still look for the module map in the pod's own folder. A module
  # map there that names the real one lets them find it, without a second definition of the module.
  s.script_phase = {
    :name => "[rrmobile] Point the pod's folder at its module map",
    :execution_position => :before_compile,
    :output_files => ["${PODS_CONFIGURATION_BUILD_DIR}/RRMobileReactNativeRecorder/RRMobileReactNativeRecorder.modulemap"],
    :script => <<~'SH'
      if [ "${CONFIGURATION_BUILD_DIR}" = "${PODS_CONFIGURATION_BUILD_DIR}" ]; then
        mkdir -p "${PODS_CONFIGURATION_BUILD_DIR}/${PRODUCT_MODULE_NAME}"
        printf 'extern module %s "../%s.modulemap"\n' "${PRODUCT_MODULE_NAME}" "${PRODUCT_MODULE_NAME}" \
          > "${PODS_CONFIGURATION_BUILD_DIR}/${PRODUCT_MODULE_NAME}/${PRODUCT_MODULE_NAME}.modulemap"
      fi
    SH
  }

  # The iOS SDK, as a Swift package (specs/platforms/react-native.md, "Name and package", rule 2).
  # While the SDK is built in this repo, RRMOBILE_IOS_SDK_PATH names the repo's root, which holds
  # Package.swift, and the package is used from its sources there (rule 3).
  local_sdk = ENV["RRMOBILE_IOS_SDK_PATH"]
  if local_sdk && !local_sdk.empty?
    spm_dependency(s,
      url: File.expand_path(local_sdk),
      requirement: {},
      products: ["RRMobileRecorder"]
    )
  else
    spm_dependency(s,
      url: "https://github.com/rrmobile-io/rrmobile",
      requirement: { kind: "exactVersion", version: rrmobile_ios_version },
      products: ["RRMobileRecorder"]
    )
  end
end
