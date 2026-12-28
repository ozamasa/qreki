# frozen_string_literal: true

require "spec_helper"
require_relative "../script/lunar_amplitude"

RSpec.describe LunarAmplitude do
  it "reproduces Brown's two series and the nominal ELP amplitude" do
    expect([described_class::AIRY, described_class::HANSEN]).to eq([22_639_542, 22_639_549])
    expect(described_class::BASE).to eq(22_639.55)
  end

  it "recovers the two fitted amplitudes independently of the stored series" do
    expect(described_class.amplitude(:de405)).to be_within(3e-10).of(22_639.58566)
    expect(described_class.amplitude(:llr)).to be_within(3e-10).of(22_639.58588)
  end

  it "identifies sin(l) by its rate and checks the shipped amplitude" do
    amplitude, _, rate = Qreki::Astronomy::MOON_LONGITUDE.first.first
    expect(rate).to be_within(1e-9).of(8328.69142462345)
    expect(amplitude).to be_within(1e-10).of(described_class.amplitude)
  end
end
