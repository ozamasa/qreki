# frozen_string_literal: true

# See docs/lunar-coefficients.md. This derivation applies only to sin(l).
module LunarAmplitude
  RAD_PER_ARCSEC = Math::PI / (180 * 3600)
  # Brown (1914), §29. Signed entries in thousandths of an arcsecond.
  AIRY = [22_639_500, 200, -33, 1, -5, -128, 7].sum
  HANSEN = [22_640_168, -548, -200, 32, 45, 9, 43, 0].sum
  BASE = Rational(AIRY + HANSEN, 2000).round(2).to_f
  # ELP/MPP02 dele and De, in arcseconds. These are model inputs.
  OFFSET = 0.01789
  FIT = { de405: -0.00006, llr: 0.00005 }.freeze

  def self.amplitude(fit = :de405)
    # Reproduce the two decimal places of B3 in the published table.
    b3 = (2 / RAD_PER_ARCSEC).round(2)
    BASE + b3 * ((OFFSET + FIT.fetch(fit)) * RAD_PER_ARCSEC)
  end
end

if $PROGRAM_NAME == __FILE__
  require_relative "../lib/qreki/coefficients"
  puts "2E = #{LunarAmplitude::BASE} arcsec"
  puts "B3 = #{2 / LunarAmplitude::RAD_PER_ARCSEC} arcsec/rad"
  LunarAmplitude::FIT.each_key { |fit| puts "#{fit}: #{LunarAmplitude.amplitude(fit)} arcsec" }
  actual = Qreki::Astronomy::MOON_LONGITUDE.first.first.first
  abort "Unexpected sin(l) amplitude: #{actual}" unless (actual - LunarAmplitude.amplitude).abs < 1e-10
end
