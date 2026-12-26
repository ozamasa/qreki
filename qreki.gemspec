# coding: utf-8
lib = File.expand_path('../lib', __FILE__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require 'qreki/version'

Gem::Specification.new do |spec|
  spec.name          = "qreki"
  spec.version       = Qreki::VERSION
  spec.authors       = ["Masaki Ozawa"]
  spec.email         = ["ozamasa123@gmail.com"]
  spec.description   = "Convert dates to the Japanese lunisolar calendar and calculate rokuyou, solar terms and equinoxes."
  spec.summary       = "Japanese lunisolar calendar (旧暦), rokuyou and solar terms"
  spec.homepage      = "https://github.com/ozamasa/qreki"
  spec.metadata["documentation_uri"] = "https://ozamasa.github.io/qreki/api/"
  spec.license       = "MIT"

  spec.required_ruby_version = ">= 3.3"
  spec.files = Dir["lib/**/*.rb", "exe/qreki", "README.md", "LICENSE.txt"]
  spec.bindir = "exe"
  spec.executables = ["qreki"]
  spec.require_paths = ["lib"]

  spec.add_development_dependency "rake", "~> 13.0"
end
