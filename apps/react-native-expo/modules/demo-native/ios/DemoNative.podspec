Pod::Spec.new do |s|
  s.name           = 'DemoNative'
  s.version        = '1.0.0'
  s.summary        = 'Native code of the Expo example app for catalog rows PLC-01, PLC-09 and NAV-21.'
  s.description    = s.summary
  s.license        = 'MIT'
  s.author         = 'rrmobile'
  s.homepage       = 'https://www.rrmobile.io'
  s.platforms      = { :ios => '17.0' }
  s.swift_version  = '5.9'
  s.source         = { git: '' }
  s.static_framework = true

  s.dependency 'ExpoModulesCore'
  # For the app delegate's React Native factory, which starts PLC-09's second root.
  s.dependency 'Expo'

  s.source_files = '**/*.{h,m,swift}'
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'SWIFT_COMPILATION_MODE' => 'wholemodule'
  }
end
