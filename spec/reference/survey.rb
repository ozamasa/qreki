# frozen_string_literal: true

# Exploratory comparison outside .NET's coverage. Output all differences as TSV.
require "qreki"
gem "when_exe", "= 0.5.0"
require "when_exe"

calendar = When.Calendar("Japanese")
years = Integer(ARGV.fetch(0, "1900"))..Integer(ARGV.fetch(1, "2099"))
abort "Invalid years" if years.begin > years.end
differences = Hash.new(0)
puts "date\tqreki\twhen_exe"
years.each do |year|
  Qreki.calendar(year).each do |day, q|
    expected = (calendar ^ When.when?(day.iso8601)).to_s
    actual = format("%04d-%02d%s%02d", q.year, q.month, q.uruu ? "=" : "-", q.day)
    next if actual == expected

    puts [day, actual, expected].join("\t")
    differences[year] += 1
  end
end
warn "#{differences.values.sum} differences: #{differences}"
