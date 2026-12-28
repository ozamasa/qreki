# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Japanese calendar date inputs" do
  it "switches dates at midnight JST, including lunar New Year and the start of spring" do
    [Date.new(2026, 2, 17), Date.new(2026, 2, 4)].each do |day|
      midnight = Time.new(day.year, day.month, day.day, 0, 0, 0, "+09:00")
      [[midnight - 1, day - 1], [midnight, day]].each do |time, expected|
        [time, time.getutc, time.to_datetime, time.getutc.to_datetime].each do |input|
          expect(Qreki::LunarDate.from_date(input)).to eq(Qreki::LunarDate.from_date(expected))
          expect(Qreki.explain(input).fetch(:date)).to eq(expected)
          expect(Qreki.calc_from_date(input).sekki).to eq(Qreki.calc_from_date(expected).sekki)
          expect(Qreki.eto(input)).to eq(Qreki.eto(expected))
          expect(Qreki.kou(input)).to eq(Qreki.kou(expected))
        end
      end
    end
  end

  it "excludes the entire starting day in JST from recurrence searches" do
    after = DateTime.iso8601("2026-02-17T01:00:00+09:00")
    [after, after.new_offset(0), after.to_time.utc, after.to_date].each do |input|
      expect(Qreki.next_occurrence(1, 1, after: input)).to eq(Date.new(2027, 2, 7))
    end
    expect(Qreki.next_occurrence(1, 1, after: Time.utc(2026, 2, 16, 14, 59, 59))).to eq(Date.new(2026, 2, 17))
  end

  it "checks month types before using either monthly or yearly phase caches" do
    Fiber.new do
      2.times do
        [2.5, 2.0, "2", false, 0, 13].each do |month|
          %i[calendar moon_phases moon_phase_times].each do |method|
            expect { Qreki.public_send(method, 2026, month) }.to raise_error(ArgumentError)
          end
        end
        annual = Qreki.moon_phase_times(2026)
        expect(Qreki.moon_phase_times(2026, 2)).to eq(annual.select { |t, _| t.month == 2 })
      end
    end.resume
  end
end
