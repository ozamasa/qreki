# frozen_string_literal: true

require "benchmark"
require "qreki"

# A fresh fiber isolates qreki's per-fiber caches for each sample.
def measure(label, &work)
  samples = Array.new(8) do
    Fiber.new do
      GC.start
      Benchmark.realtime(&work) * 1000
    end.resume
  end
  median = samples.drop(1).sort[3]
  puts format("%-24s %10.3f ms", label, median)
end

puts RUBY_DESCRIPTION
start = Qreki.ymdt2jd(2026, 1, 1, 0, 0, 0)
measure("calc cold") { Qreki.calc(2026, 1, 1) }
measure("calendar year") { Qreki.calendar(2026) }
measure("new moon daily x100") { 100.times { |i| Qreki.calc_saku(start + i) } }
measure("new moon spaced x100") { 100.times { |i| Qreki.calc_saku(start + i * 32) } }
measure("solar term x100") { 100.times { |i| Qreki.calc_chu(start + i, 15) } }
measure("moon age x100") { 100.times { |i| Qreki.moon_age(Date.new(2026, 1, 1) + i) } }
measure("reverse x336") do
  (1..12).each { |month| (1..28).each { |day| Qreki.to_date(2026, month, day) } }
end
measure("sekki_list") { Qreki.sekki_list(2026) }
measure("calendar month") { Qreki.calendar(2026,1) }
measure("moon phases year") { Qreki.moon_phases(2026) }
measure("moon phases month") { Qreki.moon_phases(2026, 2) }
if Qreki.respond_to?(:moon_phase_times)
  measure("four phases year") { Qreki.moon_phase_times(2026) }
  measure("explain") { Qreki.explain(Date.new(2033, 12, 22)) }
  measure("illumination x100") { 100.times { |i| Qreki.moon_illumination(Date.new(2026, 1, 1) + i) } }
end
if Qreki.respond_to?(:explain)
  measure("explain 30 days") { 30.times { |i| Qreki.explain(Date.new(2033, 1, 1) + i) } }
  measure("four phases year x10") { 10.times { Qreki.moon_phase_times(2026) } }
  measure("solar terms year x10") { 10.times { Qreki.solar_term_times(2026) } }
  measure("compare algorithms") { Qreki.compare_algorithms(2017) }
end
