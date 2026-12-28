# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Distance-dependent lunar light time" do
  let(:a) { Qreki::Astronomy }
  let(:epoch) { Time.utc(2000, 1, 1, 12) }
  let(:seconds) { Time.utc(1971, 2, 25, 9, 49, 14) - epoch + 0.439 }

  it "tracks independent DE440s light times at different distances" do
    # Skyfield 1.55, earth.at(ts.tt(...)).observe(moon).light_time * 86400.
    [[seconds, 1.192558147], [Time.utc(2026, 2, 17) - epoch, 1.289145773],
     [Time.utc(2026, 2, 24) - epoch, 1.235489848]].each do |s, reference|
      t = s / a::CENTURY_SECONDS
      expect(a.lunar_light_seconds(t)).to be_within(0.0005).of(reference)
      expect((t - a.lunar_emission(t)) * a::CENTURY_SECONDS).to be_within(0.0005).of(reference)
    end
  end

  it "applies the delay once to the moon and leaves the Sun and original mode alone" do
    [Date.new(1971, 2, 25), Date.new(2026, 2, 17)].each do |day|
      t = Qreki.send(:centuries, day.jd - 1.0)
      tt = t + a.correction(t) / a::CENTURY_SECONDS
      delay = a.lunar_sum(a::MOON_DISTANCE, tt) / a::LIGHT_KM_S
      sun, moon = a.angles(t, :precise)
      expect(sun).to eq(a.sun(tt) / a::RAD % 360)
      expect(moon).to eq(a.moon(tt - delay / a::CENTURY_SECONDS) / a::RAD % 360)
      expect(a.angles(t, :original)).to eq([Qreki.longitude_sun(t), Qreki.longitude_moon(t)])
    end
  end

  it "keeps the 1971 conjunction within a second without fitting that date" do
    instant = Qreki.moon_phase_times(1971, 2).key("新月")
    error = (instant - epoch) + Qreki.delta_t(instant) - seconds
    expect(error.abs).to be < 1.0
    t = seconds / a::CENTURY_SECONDS
    sun = (a.sun(t) + a.nutation(t)) / a::RAD % 360
    moon = (a.moon(a.lunar_emission(t)) + a.nutation(t)) / a::RAD % 360
    expect((sun - 336.1434556073843).abs * 3600).to be < 0.06
    expect((moon - 336.1434555988861).abs * 3600).to be < 0.5
  end
end
