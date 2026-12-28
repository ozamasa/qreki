# frozen_string_literal: true

# ruby -I/path/to/lib script/astronomy_snapshot.rb > snapshot.csv
require "qreki"

(1900..2099).each do |year|
  [:original, :precise].each do |mode|
    phases = Qreki.moon_phase_times(year, algorithm: mode)
    terms = Qreki.solar_term_times(year, algorithm: mode)
    (phases.to_a + terms.to_a).sort.each { |time, name| puts [mode, name, time.to_r].join(",") }
  end
  (1..12).each do |month|
    date = Date.new(year, month, 15)
    puts [date, Qreki.moon_age(date), Qreki.moon_illumination(date)].join(",")
  end
  Qreki.calendar(year).each do |date, q|
    old = Qreki.calc_kyureki(date.year, date.month, date.day, algorithm: :original)
    puts [date, q.year, q.month, q.uruu, q.day, q.rokuyou, q.sekki, *old].join(",")
  end
end
