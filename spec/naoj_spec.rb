# frozen_string_literal: true

require "spec_helper"

RSpec.describe "NAOJ 暦要項 朔弦望 (JST)" do
  it "keeps the late February 2017 conjunction on the 26th across all APIs" do
    first = Date.new(2017, 2, 26)
    expect(Qreki.calc_from_date(first - 1)).to have_attributes(month: 1, day: 29)
    expect(Qreki.to_date(2017, 2, 1)).to eq(first)
    expect(Qreki.to_date(2017, 2, 30)).to eq(Date.new(2017, 3, 27))
    expect(Qreki.to_date(2017, 3, 1)).to eq(Date.new(2017, 3, 28))
    expect(Qreki.valid_date?(2017, 1, 30)).to be(false)
    instant = Time.new(2017, 2, 26, 23, 58, 0, "+09:00")
    expect(Qreki.lunar_month(2017, 1).next_saku).to eq(instant)
    expect(Qreki.lunar_month(2017, 2).saku).to eq(instant)
    expect(Qreki.moon_age(first)).to be > 29
    expect(Qreki.moon_age(first + 1)).to be_within(1.0 / 86_400).of(0.5 + 2.0 / 1440)
  end

  rows = File.readlines(File.join(__dir__, "reference/naoj.txt")).map(&:split)
  (2010..2027).each do |year|
    it "matches every new and full moon date and checks conjunction times in #{year}" do
      expected = {}
      rows.each do |iso, clock, phase|
        next unless iso.start_with?("#{year}-")

        date = Date.iso8601(iso)
        expected[date] = { "朔" => "新月", "望" => "満月" }.fetch(phase)
        next unless phase == "朔"

        lunar = Qreki.calc_from_date(date)
        expect(lunar.day).to eq(1), iso
        month = Qreki.lunar_month(lunar.year, lunar.month, uruu: lunar.uruu)
        expect(month.saku.to_date).to eq(date)
        expect(month.saku).to be_within(300).of(Time.new("#{iso}T#{clock}:00+09:00"))
      end
      expect(expected.size).to be_between(24, 25)
      expect(Qreki.moon_phases(year)).to eq(expected)
    end
  end
end
