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
