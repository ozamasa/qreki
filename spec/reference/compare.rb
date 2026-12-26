# frozen_string_literal: true

require "qreki"
gem "when_exe", "= 0.5.0"
require "when_exe"

calendar = When.Calendar("Japanese")
dotnet = File.readlines(ARGV.fetch(0), chomp: true)
dates = Date.new(1960, 1, 28)..Date.new(2050, 1, 22)
errors = 0
dates.each_with_index do |date, index|
  q = Qreki.calc_from_date(date)
  actual = format("%04d-%02d%s%02d", q.year, q.month, q.uruu ? "=" : "-", q.day)
  other = (calendar ^ When.when?(date.iso8601)).to_s
  row = dotnet.fetch(index)
  next if other == actual && row == "#{date} #{actual}"

  warn "#{date} qreki=#{actual} when_exe=#{other} .NET=#{row}" if errors < 10
  errors += 1
end
abort "Unexpected .NET row count" unless dotnet.size == dates.count
abort "#{errors} calendar mismatches" unless errors.zero?
puts "#{dotnet.size} dates matched when_exe and JapaneseLunisolarCalendar"
