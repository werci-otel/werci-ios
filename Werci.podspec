Pod::Spec.new do |s|
  s.name         = 'Werci'
  s.version      = '0.1.0'
  s.summary      = 'Werci client telemetry SDK: logs, errors, crashes, hangs, screens and network as OTLP.'
  s.homepage     = 'https://github.com/werci-otel/werci-ios'
  s.license      = { :type => 'Proprietary', :text => 'Copyright Werci. All rights reserved.' }
  s.author       = 'Werci'
  s.source       = { :git => 'https://github.com/werci-otel/werci-ios.git', :tag => s.version.to_s }

  s.ios.deployment_target = '15.0'
  s.vendored_frameworks = 'Werci.xcframework'
  # Run Script build phase that sets WerciBuildId: "${PODS_ROOT}/Werci/tools/build-id/werci-build-id.sh"
  s.preserve_paths = 'tools/build-id/werci-build-id.sh'
end
