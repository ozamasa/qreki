# frozen_string_literal: true

# Sensitivity at DE440s TT events. No changes to the production model.
require "benchmark"
require "qreki"
a = Qreki::Astronomy
legacy_delay = 1.28 / a::CENTURY_SECONDS # v0.5.0 benchmark only
events = File.readlines(File.expand_path("../spec/reference/de440s.txt", __dir__)).map do |row|
  body, angle, ms = row.split
  [body, angle.to_f, ms.to_f / 1000 / a::CENTURY_SECONDS]
end
errors = Hash.new { |h, key| h[key] = [] }
events.each do |body, angle, t|
  sun = a.sun(t)
  unadjusted = sun + a::PRECESSION_ADJUSTMENT * t * a::ARCSECOND
  if body == "S"
    nutation = a.nutation(t)
    variants = { solar: sun + nutation, solar_without_rate: unadjusted + nutation }
  else
    moon = a.moon(t - legacy_delay)
    current = a.moon(a.lunar_emission(t))
    variants = { fixed: moon - sun, distance: current - sun,
                 no_delay: a.moon(t) - sun, without_solar_rate: current - unadjusted }
  end
  variants.each do |key, value|
    errors[key] << ((value / a::RAD - angle + 180) % 360 - 180).abs * 3600
  end
end
errors.each do |key, values|
  puts format("%-20s n=%d mean=%.6f max=%.6f arcsec", key, values.size, values.sum / values.size, values.max)
end

# Same sample of TT epochs, alternating order to reduce warm-up effects.
times = events.select { |body, _, _| body == "M" }.map(&:last).each_slice(10).map(&:first)
variants = {
  fixed: ->(t) { a.moon(t - legacy_delay) },
  distance: ->(t) { a.moon(a.lunar_emission(t)) }
}
samples = Hash.new { |h, k| h[k] = [] }
8.times do |i|
  (i.even? ? variants.to_a : variants.to_a.reverse).each do |name, fn|
    elapsed = Benchmark.realtime { times.each(&fn) }
    samples[name] << elapsed * 1000 unless i.zero?
  end
end
samples.each { |name, ms| puts format("%s moon x%d %.3f ms", name, times.size, ms.sort[3]) }
