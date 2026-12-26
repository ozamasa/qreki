# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Conjunction search and apparent longitudes" do
  [:original, :precise].each do |mode|
    it "selects the preceding lunation near the vernal equinox (#{mode})" do
      { "1900-03-27" => "1900-03-01", "2020-03-21" => "2020-02-24",
        "2020-03-24" => "2020-02-24", "2020-03-25" => "2020-03-24" }.each do |from, expected|
        jd = Date.iso8601(from).jd - 1
        actual = Fiber.new { Qreki.calc_saku(jd, algorithm: mode) }.resume
        expect(Date.jd(actual.floor + 1)).to eq(Date.iso8601(expected))
      end
    end

    it "switches at the conjunction without jumping ahead (#{mode})" do
      instant = Qreki.calc_saku(Date.new(2020, 3, 25).jd - 1, algorithm: mode)
      previous = Qreki.calc_saku(instant - 1.0 / 86_400, algorithm: mode)
      expect(instant - previous).to be_between(29, 30)
      [instant, instant + 1.0 / 86_400].each do |jd|
        actual = Qreki.calc_saku(jd, algorithm: mode)
        expect(actual).to be <= jd
        expect(actual).to be_within(0.01 / 86_400).of(instant)
      end
    end

    it "agrees with a fresh calculation for repeated dates and reverse queries (#{mode})" do
      base = Date.new(2020, 3, 21).jd - 1
      [0, -2, 1, 4, 2, 31, -25].each do |offset|
        jd = base + offset
        fresh = Fiber.new { Qreki.calc_saku(jd, algorithm: mode) }.resume
        expect(Qreki.calc_saku(jd, algorithm: mode)).to eq(fresh)
      end
    end

    it "returns the latest crossing at each sampled midnight (#{mode})" do
      years = ENV["QREKI_FULL_SCAN"] == "1" ? (1900..2099) : [2020]
      years.each do |year|
        previous = nil
        (Date.new(year, 1, 1).jd - 1...Date.new(year + 1, 1, 1).jd - 1).each do |jd|
          actual = Qreki.calc_saku(jd, algorithm: mode)
          raise "invalid age at #{jd}" unless (jd - actual).between?(0, 30)
          if previous
            gap = actual - previous
            raise "skipped lunation at #{jd}" unless gap.abs < 1e-6 || (gap.between?(29, 30) && actual > jd - 1)
          end
          previous = actual
        end
      end
    end
  end

  # DE440s geocentric apparent longitudes, Skyfield 1.55. The reference
  # instants use the same delta T as qreki, so the test isolates the series.
  it "tracks conjunctions across the supported precision interval" do
    [[1900, 1, 1, 22, 51, 58.712], [2017, 2, 26, 23, 58, 21.293],
     [2033, 12, 22, 3, 46, 19.207], [2097, 1, 13, 23, 59, 50.689]].each do |parts|
      jd = Qreki.ymdt2jd(*parts)
      expect(Qreki.calc_saku(jd + 2)).to be_within(1.0 / 86_400).of(jd)
    end
  end

  it "assigns solar terms near JST midnight to the correct day" do
    [[1950, 1, 20, 34.816, "大寒"], [1964, 9, 7, 26.508, "白露"]].each do |y, m, d, sec, name|
      jd = Qreki.ymdt2jd(y, m, d, 23, 59, sec)
      expect(Qreki.calc_chu(jd + 1, 15)).to be_within(3.0 / 86_400).of(jd)
      expect(Qreki.sekki(y, m, d)).to eq(name)
      expect(Qreki.sekki(y, m, d + 1)).to be_empty
    end
  end
end
