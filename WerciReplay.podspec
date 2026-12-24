Pod::Spec.new do |s|
  s.name         = 'WerciReplay'
  s.version      = '0.2.1'
  s.summary      = 'Optional session replay for Werci: masked screenshots as rrweb segments (preview).'
  s.homepage     = 'https://github.com/werci-otel/werci-ios'
  s.license      = { :type => 'Proprietary', :text => 'Copyright Werci. All rights reserved.' }
  s.author       = 'Werci'
  s.source       = { :git => 'https://github.com/werci-otel/werci-ios.git', :tag => s.version.to_s }

  s.ios.deployment_target = '15.0'
  s.vendored_frameworks = 'WerciReplay.xcframework'
  s.dependency 'Werci', s.version.to_s
end
