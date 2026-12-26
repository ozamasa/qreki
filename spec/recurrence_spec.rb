# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Lunar recurrence and enumeration" do
  let(:year) { Qreki.lunar_year(2033) }
  let(:date) { Qreki::LunarDate.new(2033, 11, 30) }

  it "enumerates complete lunar years including the leap month" do
    expect(year.each.size).to eq(13)
    expect(year.find(&:leap?).month).to eq(11)
    expect(year.select(&:large?).size).to eq(7)
    expect(year.flat_map { |m| m.map(&:to_date) }).to eq((year.first_date..year.last_date).to_a)
    expect(year.find(&:leap?).each.size).to eq(29)
    expect(date.days_in_year).to eq(384)
    expect(date.days_in_month).to eq(30)
    expect(date.beginning_of_year.yday).to eq(1)
    expect(date.end_of_year.yday).to eq(384)
  end

  it "counts months through a leap month, clamping only once" do
    expect((date >> 2).to_s).to eq("2033年12月30日")
    expect((date << -2).prev_month(2)).to eq(date)
    expect(date.next_month(0)).to eq(date)
    expect(date.prev_day(-3)).to eq(date.next_day(3))
    expect(date.next_year(2).year).to eq(2035)
    expect(date.prev_year(2).year).to eq(2031)
    first = date.beginning_of_year
    expect(first.next_month(12).month).to eq(12)
    expect(first.next_year.month).to eq(1)
    expect { date.next_month(1.2) }.to raise_error(TypeError)
  end

  it "uses explicit policies when the original birthday does not exist" do
    leap = date.next_day
    expect(leap.anniversary(2034, leap_month: :skip)).to be_nil
    expect(leap.anniversary(2034).to_s).to eq("2034年11月1日")
    expect(leap.anniversary(2033)).to eq(leap)
    last = Qreki::LunarDate.new(2033, 12, 30)
    expect(last.anniversary(2025, missing_day: :skip)).to be_nil
    expect(last.anniversary(2025).day).to eq(29)
    expect { leap.anniversary(2034, leap_month: :unknown) }.to raise_error(ArgumentError)
  end

  it "finds strictly future dates, including when the Gregorian year has changed" do
    dates = Qreki.occurrences(8, 15, years: 2026..2027)
    expect(dates).to eq([Date.new(2026, 9, 25), Date.new(2027, 9, 15)])
    expect(Qreki.next_occurrence(8, 15, after: dates.first)).to eq(dates.last)
    expect(Qreki.next_occurrence(12, 1, after: Date.new(2034, 1, 2))).to eq(Date.new(2034, 1, 20))
    expect(Qreki.next_occurrence(11, 1, after: date.to_date, uruu: true)).to eq(Date.new(2033, 12, 22))
    expect(Qreki.next_occurrence(11, 30, after: date.to_date, uruu: true, within: 1)).to be_nil
    expect(Qreki.occurrences(11, 30, years: [2033], uruu: true, missing_day: :last_day))
      .to eq([Date.new(2034, 1, 19)])
  end

  it "skips absent days or uses the last day of every lunar month" do
    expect(Qreki.monthly(2033, day: 1)).to eq(year.map(&:first_date))
    expect(Qreki.monthly(2033, day: 1, include_leap: false).size).to eq(12)
    expect(Qreki.monthly(2033, day: 30)).to eq(year.select(&:large?).map(&:last_date))
    expect(Qreki.monthly(2033, day: 30, missing_day: :last_day)).to eq(year.map(&:last_date))
    expect { Qreki.monthly(2033, day: 31) }.to raise_error(ArgumentError)
    expect { Qreki.occurrences(0, 1, years: []) }.to raise_error(ArgumentError)
    expect { Qreki.next_occurrence(1, 1, within: 0) }.to raise_error(ArgumentError)
  end
end
