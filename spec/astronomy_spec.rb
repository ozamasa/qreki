# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Astronomical timing against NAOJ" do
  %w[naoj terms].each do |name|
    it "improves mean absolute timing error for #{name} over 0.2.1" do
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
    [:original, :precise].each do |mode|
      expect(Qreki.calc_from_date(date, algorithm: mode)).to have_attributes(month: 2, day: 1)
    end
  end
end
