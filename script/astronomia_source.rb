# frozen_string_literal: true

# Read the pinned package as data. Never execute third-party JavaScript.
require "digest"
require "json"
require "open3"

class AstronomiaSource
  SHA256 = "a23ee36a8a8bb58b778f11ca629ca2d191687138a068907a4fdc5b5755d6490b"

  def initialize(path)
    @archive = File.expand_path(path)
    abort "Expected astronomia 4.3.1 (sha256 #{SHA256})" unless Digest::SHA256.file(@archive).hexdigest == SHA256
  end

  def read(path)
    content, status = Open3.capture2("tar", "-xOzf", @archive, "package/#{path}")
    abort "Cannot read #{path}" unless status.success?
    content
  end

  def table(path)
    literal = read(path).match(/const m = (\{.*?\n\});/m)[1]
    JSON.parse(literal.gsub(/^  (\w+):/, '  "\1":'))
  end
end
