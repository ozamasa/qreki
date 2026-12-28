# frozen_string_literal: true

# Compare in TT to isolate the longitude series from future Earth rotation.
# Columns: body, longitude (degrees), TT ms since J2000, Skyfield delta T ms.
require "qreki"

events = []
(1900..2099).each do |year|
  phases = Qreki.moon_phase_times(year)
  terms = Qreki.solar_term_times(year)
  calendar = phases.filter_map { |t, name| [t.to_date, name] if %w[新月 満月].include?(name) }.to_h
  abort "phase dates: #{year}" unless calendar == Qreki.moon_phases(year)
  abort "solar dates: #{year}" unless terms.transform_keys(&:to_date) == Qreki.sekki_list(year)
  events.concat(phases.to_a + terms.to_a)
end
rows = File.readlines(File.join(__dir__, "de440s.txt"))
abort "unexpected event count" unless rows.size == 14_695 && events.size == rows.size

phase_errors = []
errors = Hash.new { |h, k| h[k] = [] }
rotation = Hash.new { |h, k| h[k] = [] }
shifted = []
epoch = Time.utc(2000, 1, 1, 12)
events.sort_by(&:first).zip(rows).each do |(time, name), line|
  body, angle, millis, reference_dt = line.split
  moon = body == "M"
  expected = moon ? Qreki::PHASE_NAMES.fetch(angle.to_i / 90) : Qreki::TERMS.fetch(angle.to_i / 15)
  abort "event mismatch at #{time}: #{name} vs #{expected}" unless name == expected
  delta = Qreki.delta_t(time)
  tt = millis.to_i / 1000.0
  error = (time - epoch) + delta - tt
  phase_errors << [error.abs, time, name] if moon
  errors[moon ? name : "二十四節気"] << error.abs
  rotation[time.year / 50 * 50] << (delta - reference_dt.to_i / 1000.0).abs
  other = (epoch + tt - reference_dt.to_i / 1000.0).getlocal("+09:00")
  shifted << [time, name, other] unless time.to_date == other.to_date
  abort "TT mismatch #{time} #{name}: #{error}s" if error.abs > (moon ? 1.5 : 3)
end

errors.each do |name, values|
  mean = values.sum / values.size
  puts format("%s n=%d mean=%.3fs max=%.3fs", name, values.size, mean, values.max)
  abort "mean error too large" if mean > (name == "二十四節気" ? 0.8 : 0.25)
end
# Track the distribution as well as the worst individual event.
sorted = phase_errors.sort_by(&:first)
values = sorted.map(&:first)
mean = values.sum / values.size
rms = Math.sqrt(values.sum { |e| e * e } / values.size)
p99 = values.fetch((values.size * 0.99).ceil - 1)
maximum, time, phase = sorted.last
puts format("phases n=%d mean=%.6f rms=%.6f p99=%.6f max=%.6f s (%s %s JST)",
            values.size, mean, rms, p99, maximum, time.to_date, phase)
abort "phase distribution regression" unless mean < 0.17 && p99 < 0.54 && maximum < 1.0

rotation.each do |year, values|
  puts format("%d-%d mean absolute delta T difference %.2fs", year, year + 49, values.sum / values.size)
end
shifted.each { |entry| puts entry.join(" ") }

samples = File.readlines(File.join(__dir__, "illumination.txt"))
abort "unexpected illumination count" unless samples.size == 2400
fractions = samples.each_with_index.map do |line, index|
  day = Date.new(1900 + index / 12, index % 12 + 1, 15)
  difference = (Qreki.moon_illumination(day) - Float(line)).abs
  abort "illumination mismatch #{day}: #{difference}" if difference > 0.0003
  difference
end
puts format("illumination n=%d mean=%.8f max=%.8f", fractions.size, fractions.sum / fractions.size, fractions.max)
