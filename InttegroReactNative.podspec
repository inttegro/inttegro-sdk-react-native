require 'json'

package = JSON.parse(File.read(File.join(__dir__, 'package.json')))

Pod::Spec.new do |spec|
  spec.name = 'InttegroReactNative'
  spec.version = package['version']
  spec.summary = package['description']
  spec.homepage = package['homepage'] || 'https://inttegro.com'
  spec.license = package['license']
  spec.author = package['author']
  spec.source = {
    git: 'https://github.com/inttegro/inttegro-sdk-react-native.git',
    tag: "v#{spec.version}",
  }
  spec.source_files = 'ios/**/*.{h,m,mm,swift}'
  spec.ios.deployment_target = '16.0'
  spec.requires_arc = true

  spec.dependency 'Inttegro', '0.5.0'
  # CocoaPods places a Swift static library's generated header outside Headers/Public.
  spec.pod_target_xcconfig = {
    'HEADER_SEARCH_PATHS' => '$(inherited) "$(PODS_CONFIGURATION_BUILD_DIR)/Inttegro/Swift Compatibility Header"',
  }
  install_modules_dependencies(spec)
end
