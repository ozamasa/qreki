# frozen_string_literal: true

require "benchmark"
require "qreki"

puts "qreki #{Qreki::VERSION} / #{RUBY_DESCRIPTION}"
Benchmark.bm(20) do |b|
  b.report("calendar 2026") { Qreki.calendar(2026) }
  b.report("lunar years x10") { (2025..2034).each { |y| Qreki.lunar_year(y) } }
  b.report("reverse x336") do
    (1..12).each { |m| (1..28).each { |d| Qreki.to_date(2026, m, d) } }
  end
end
