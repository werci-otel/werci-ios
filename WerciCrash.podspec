Pod::Spec.new do |s|
  s.name         = 'WerciCrash'
  s.version      = '0.1.0'
  s.summary      = 'Optional in-process crash reporter for Werci, backed by KSCrash.'
  s.homepage     = 'https://github.com/werci-otel/werci-ios'
  s.license      = { :type => 'Proprietary', :text => 'Copyright Werci. All rights reserved.' }
  s.author       = 'Werci'
  s.source       = { :git => 'https://github.com/werci-otel/werci-ios.git', :tag => s.version.to_s }

  s.ios.deployment_target = '15.0'
  s.vendored_frameworks = 'WerciCrash.xcframework'   # static; KSCrash comes from the dependency below
  s.dependency 'Werci', s.version.to_s
  s.dependency 'KSCrash/Recording', '~> 2.6.0'
end
