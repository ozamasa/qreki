# frozen_string_literal: true

# Change only the lunar longitude series, with the same solar model and delay.
require "qreki"
require_relative "../script/astronomia_source"

a = Qreki::Astronomy
source = AstronomiaSource.new(ARGV.fetch(0))
# DE440s TT at the largest absolute residual, seconds since J2000.
epoch = Time.utc(1971, 2, 25, 9, 49, 14) - Time.utc(2000, 1, 1, 12) + 0.439
tt = epoch / a::CENTURY_SECONDS
nutation = a.nutation(tt)
sun = (a.sun(tt) + nutation) / a::RAD % 360
moon = (a.moon(a.lunar_emission(tt)) + nutation) / a::RAD % 360
puts format("apparent longitude (deg) sun=%.10f moon=%.10f delay=%.9f s", sun, moon, a.lunar_light_seconds(tt))

[["selected", nil], ["standard", "elpMppDe"], ["full", "elpMppDeFull"]].each do |name, filename|
  if filename
    table = source.table("data/#{filename}.js")
    raise "different mean polynomial" unless table.fetch("W1") == a::MOON_MEAN
    orders = table.fetch("L").sort_by { |key, _| key.to_i }.map(&:last)
  end
  residual = lambda do |seconds|
    t = (epoch + seconds) / a::CENTURY_SECONDS
    u = a.lunar_emission(t)
    delta = 0.0
    if filename
      orders.each_with_index do |rows, i|
        delta += (a.lunar_sum(rows, u) - a.lunar_sum(a::MOON_LONGITUDE.fetch(i, []), u)) * u**i
      end
    end
    phase = a.moon(u) - a.sun(t)
    Math.atan2(Math.sin(phase), Math.cos(phase)) / a::ARCSECOND + delta
  end
  left, right = -2.0, 2.0
  raise "no bracket" unless residual.call(left) < 0 && residual.call(right) > 0
  24.times do
    mid = (left + right) / 2
    residual.call(mid).negative? ? left = mid : right = mid
  end
  puts format("%s: %+.6f arcsec, %+.6f s", name, residual.call(0), right)
end
