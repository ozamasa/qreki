# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Astronomical timing against NAOJ" do
  %w[naoj terms].each do |name|
    it "improves mean absolute timing error for #{name} over the original approximation" do
      samples = File.readlines(File.join(__dir__, "reference", "#{name}.txt")).map(&:split)
      samples.reject! { |_, _, phase| phase == "望" }
      expect(samples.size).to eq(name == "terms" ? 432 : 223)
      errors = samples.map do |iso, clock, event|
        date = Date.iso8601(iso)
        hour, minute = clock.split(":").map(&:to_i)
        jd = Qreki.ymdt2jd(date.year, date.month, date.day, hour, minute, 0)
        expect(Qreki.sekki(date.year, date.month, date.day)).to eq(event) unless event == "朔"
        [:original, :precise].map do |algorithm|
          actual = if event == "朔"
                     Qreki.calc_saku(jd + 2, algorithm: algorithm)
                   else
                     Qreki.calc_chu(jd + 2, 15, algorithm: algorithm)
                   end
          ((actual - jd) * 86_400).abs
        end
      end
      old, improved = errors.transpose
      expect(improved.sum).to be < old.sum / 2
      expect(improved.max).to be < (name == "terms" ? 150 : 75)
    end
  end

  it "keeps the selected calculation mode local to one call" do
    expect { Qreki.calc(2026, 1, 1, algorithm: :typo) }.to raise_error(ArgumentError)
    date = Date.new(2017, 2, 26)
    expect(Qreki.calc_from_date(date)).to have_attributes(month: 2, day: 1)
    expect(Qreki.calc_from_date(date, algorithm: :original)).to have_attributes(month: 1, day: 30)
    expect(Qreki.calc_from_date(date, algorithm: :precise)).to have_attributes(month: 2, day: 1)
  end

  it "finds the conjunction by the lunar and solar longitude crossing" do
    midnight = Qreki.ymdt2jd(2017, 2, 27, 0, 0, 0)
    instant = Qreki.calc_saku(midnight + 2)
    expect(Qreki.calc_saku(midnight)).to be_within(1.0 / 86_400).of(instant)
    t = (instant - 2451544.875) / 36_525
    sun, moon = Qreki::Astronomy.angles(t, :precise)
    expect((moon - sun + 180) % 360 - 180).to be_within(0.0002).of(0)
  end
end
