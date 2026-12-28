# frozen_string_literal: true

require "spec_helper"

RSpec.describe Qreki::Astronomy do
  let(:a) { described_class }

  it "converts JST, Unix time and J2000 using the midnight convention" do
    expect(a::J2000).to eq(2_451_545.0)
    expect(a::CENTURY_SECONDS).to eq(3_155_760_000)
    expect(a::UNIX_MIDNIGHT).to eq(2_440_587.375)
    expect(Qreki.send(:observation_jd, Time.at(0))).to eq(a::UNIX_MIDNIGHT)
    expect(Qreki.send(:centuries, Qreki.ymdt2jd(2000, 1, 1, 21, 0, 0))).to eq(0)
    expect(Qreki.send(:jst_time, a::UNIX_MIDNIGHT)).to eq(Time.at(0))
    [1900, 2100].each do |year|
      boundary = Qreki.send(:centuries, Date.new(year).jd - 1.0)
      expect(a::PRECISE.cover?(boundary.prev_float)).to eq(year == 2100)
      expect(a::PRECISE.cover?(boundary)).to eq(year == 1900)
    end
  end

  it "matches Gregorian month boundaries independently of the arithmetic approximation" do
    (1800..2199).each do |year|
      (1..12).each do |month|
        [1, -1].each do |day|
          d = Date.new(year, month, day)
          jd = Qreki.ymdt2jd(year, month, d.day, 0, 0, 0)
          expect(jd).to eq(d.jd - 1)
          expect(Qreki.jd2ymdt(jd).first(3)).to eq([year, month, d.day])
        end
      end
    end
  end

  it "reproduces the QREKI.AWK search steps within half a rounding unit" do
    expect(a::MEAN_LUNATION).to eq(29.530589)
    expect(a::SOLAR_STEP_DAYS).to eq(365.2)
    expect(a::MONTH_ESTIMATE).to eq(29.53)
    relative = a::LUNAR_RATE - a::SOLAR_RATE
    expect((relative * a::MEAN_LUNATION / a::CENTURY_DAYS - 360).abs).to be < 0.000007
    expect((2 * relative - 477198.868).round(2)).to eq(413335.35)
    expect((2 * relative).round(2)).to eq(890534.22)
  end

  it "checks the scale of the physical approximations" do
    expect(a::AU_KM).to eq(149_597_870.7)
    expect(a::LUNAR_PRECESSION).to eq(5028.79695)
    orbital_speed = 2 * Math::PI * a::AU_KM / (365.25 * 86400)
    expect(orbital_speed / a::LIGHT_KM_S / a::ARCSECOND).to be_within(0.01).of(a::ABERRATION)
  end

  it "checks all seven delta T polynomial branches in seconds" do
    { 1900 => -2.79, 1920 => 21.2, 1950 => 29.07, 1975 => 45.45,
      2000 => 63.86, 2010 => 66.7006, 2050 => 93.0 }.each do |year, seconds|
      expect(a.delta_t(year.to_f)).to be_within(0.000001).of(seconds)
    end
  end

  it "keeps the selected series orders, amplitude units and column counts" do
    expect(a::EARTH_LONGITUDE.map(&:length)).to eq([160, 15, 3])
    expect(a::EARTH_RADIUS.map(&:length)).to eq([6, 1])
    expect(a::MOON_LONGITUDE.map(&:length)).to eq([465, 23])
    expect(a::MOON_MEAN.length).to eq(5)
    expect(a::NUTATION.size).to eq(30)
    expect(a::NUTATION.map(&:size).uniq).to eq([7])
    expect([a::MOON_LATITUDE.size, a::MOON_DISTANCE.size]).to eq([26, 32])
    expect(a::MOON_LONGITUDE.flatten(1).all? { |r| r.size == 6 && r.first.abs >= 0.01 }).to be(true)
    expect((a::MOON_LATITUDE + a::MOON_DISTANCE).all? { |r| r.size == 6 && r.first.abs >= 5 }).to be(true)
  end

  it "cross-checks the legacy equinox day approximations against longitude crossings" do
    (1980..2099).each do |y|
      terms = Qreki.sekki_list(y)
      expect(Qreki.shunbun(y).day).to eq(terms.key("春分").day)
      expect(Qreki.shuubun(y).day).to eq(terms.key("秋分").day)
    end
  end
end
