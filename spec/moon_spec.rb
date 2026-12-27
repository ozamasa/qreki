require "spec_helper"

RSpec.describe Qreki do
  let(:phases) { Qreki.moon_phase_times(2026, 2) }

  it "lists all four phases in JST while retaining the date API" do
    expect(phases.values).to eq(%w[満月 下弦 新月 上弦])
    expect(phases.keys.map(&:day)).to eq([2, 9, 17, 24])
    expect(phases.keys.map(&:utc_offset).uniq).to eq([32_400])
    expect(Qreki.moon_phases(2026, 2)).to eq({Date.new(2026, 2, 2) => "満月", Date.new(2026, 2, 17) => "新月"})
    expect(Qreki.moon_phase_times(2026).keys.select { |t| t.month == 2 }.map(&:to_i)).to eq(phases.keys.map(&:to_i))
  end

  it "uses absolute instants for age and skips an exact phase when searching ahead" do
    t = phases.key("新月")
    expect(Qreki.moon_age(t)).to be_within(0.00001).of(0)
    expect(Qreki.moon_age(t.getutc.to_datetime)).to eq(Qreki.moon_age(t))
    expect(Qreki.moon_age(t.to_date)).to eq(Qreki.moon_age(Time.utc(2026, 2, 17, 3)))
    expect(Qreki.next_new_moon(t - 1)).to be_within(0.01).of(t)
    following = Qreki.next_new_moon(t)
    expect(following.to_date).to eq(Date.new(2026, 3, 19))
    expect(Qreki.lunation_length(t + 60)).to be_within(0.00001).of((following - t) / 86400)
    expect(Qreki.next_full_moon(phases.key("満月")).to_date).to eq(Date.new(2026, 3, 3))
  end

  it "matches Skyfield fraction_illuminated with DE440s at 03 UTC" do
    {2 => 0.999156, 9 => 0.539784, 13 => 0.185598, 17 => 0.001728, 24 => 0.456066}.each do |day, fraction|
      expect(Qreki.moon_illumination(Date.new(2026, 2, day))).to be_within(0.0002).of(fraction)
    end
  end

  it "reports model differences and midnight events" do
    changed = Qreki.compare_algorithms(2017).select { |row| row[:date_changed] }
    expect(changed.size).to eq(1)
    expect(Qreki.near_midnight(2097, minutes: 1).map { |r| r[:name] }).to include("新月")
    expect(Qreki.delta_t(Date.new(1899))).to be_nil
    expect(Qreki.delta_t(Date.new(2000))).to be_between(63, 65)
    expect { Qreki.near_midnight(2026, minutes: -1) }.to raise_error(ArgumentError)
    expect { Qreki.moon_phase_times(2026, algorithm: :unknown) }.to raise_error(ArgumentError)
  end

  it "explains a month without a principal term in a twelve-month interval" do
    row = Qreki.explain(Date.new(2033, 8, 25))
    expect(row[:reason]).to eq(:twelve_months)
    expect(row[:month][:chuki]).to be_empty
    expect(row[:leap_month]).to be_nil
  end

  it "shows the two winter terms, leap month and subsequent empty month" do
    row = Qreki.explain(Date.new(2033, 12, 24))
    expect(row[:months].first[:chuki].values).to eq(%w[小雪 冬至])
    expect(row[:solstices].map(&:year)).to eq([2033, 2034])
    expect(row[:month_count]).to eq(13)
    expect(row[:reason]).to eq(:first_without_chuki)
    expect(row[:month]).to eq(row[:leap_month])
    expect(row[:day]).to eq(3)
    expect(row[:saku].to_date).to eq(Date.new(2033, 12, 22))
    expect(row[:next_saku].to_date).to eq(row[:month][:last_date] + 1)
    expect(Qreki.explain(Date.new(2034, 2, 20))[:reason]).to eq(:leap_already_assigned)
  end
end

RSpec.describe "Astronomical boundaries and cached evidence" do
  it "selects the calculation interval at JST midnight" do
    [1900, 2100].each do |year|
      t = Time.new(year, 1, 1, 0, 0, 0, "+09:00")
      expect(Qreki.delta_t(t - 0.001).nil?).to eq(year == 1900)
      expect(Qreki.delta_t(t.getutc).nil?).to eq(year == 2100)
      expect(Qreki.delta_t(t.to_datetime).nil?).to eq(year == 2100)
    end
  end

  it "resolves instants on both sides of the same floating point Julian date" do
    phases = Qreki.moon_phase_times(2026, 2)
    t = phases.key("新月")
    tick = Rational(1, 100_000)
    expect(Qreki.moon_age(t - tick)).to be > 29
    expect(Qreki.moon_age(t)).to eq(0)
    expect(Qreki.moon_age(t + tick)).to be < 0.001
    expect(Qreki.lunation_length(t - tick)).to eq(Qreki.lunation_length(t - 3600))
    expect(Qreki.next_new_moon(t - tick)).to eq(t)
    expect(Qreki.next_new_moon(t.to_datetime)).to be > t
    full = phases.key("満月")
    expect(Qreki.next_full_moon((full - tick).to_datetime)).to eq(full)
    expect(Qreki.next_full_moon(full)).to be > full
  end

  it "crosses December without missing the first new moon" do
    expect(Qreki.next_new_moon(Date.new(2025, 12, 31))).to eq(Qreki.moon_phase_times(2026).key("新月"))
  end

  it "isolates returned hashes, names, times and the shared month records" do
    date = Date.new(2033, 12, 22)
    r = Qreki.explain(date)
    expect(r.leap_month).to eq(r[:month])
    expect(r.winter_solstices).to eq(r[:solstices])
    expect(r.new_moon.to_date).to eq(date)
    expect(r.next_new_moon.to_date).to eq(r[:month][:last_date] + 1)
    expect(r.principal_terms).to be_empty
    r.months.first[:chuki].clear
    r.new_moon.utc
    Qreki.moon_phase_times(2033).values.first.clear
    Qreki.solar_term_times(2033).clear
    expect(Qreki.explain(date).months.first[:chuki].values).to eq(%w[小雪 冬至])
    expect(Qreki.explain(date).new_moon.utc_offset).to eq(32_400)
    expect(Qreki.moon_phase_times(2033).values.first).not_to be_empty
    expect(Qreki.solar_term_times(2033).size).to eq(24)
  end

  it "gives identical results across cold and warm fibers and threads" do
    run = lambda do
      [Qreki.moon_phase_times(2017, 2), Qreki.solar_term_times(2017),
       Qreki.explain(Date.new(2017, 2, 26)).reason, Qreki.compare_algorithms(2017)]
    end
    expected = run.call
    expect(run.call).to eq(expected)
    expect(Fiber.new { run.call }.resume).to eq(expected)
    threads = Array.new(2) { Thread.new { run.call } }
    threads.each { |thread| expect(thread.value).to eq(expected) }
  end
end

RSpec.describe "Winter interval evidence" do
  it "assigns every principal term to its civil month and reproduces the conversion" do
    years = ENV["QREKI_FULL_SCAN"] == "1" ? (1900..2099) : [2017, 2033, 2034]
    years.each do |year|
      result = Qreki.explain(Date.new(year, 12, 31))
      terms = Qreki.sekki_list(year).merge(Qreki.sekki_list(year + 1))
      result.months.each do |month|
        range = month[:first_date]..month[:last_date]
        expected = terms.select { |d, n| range.cover?(d) && Qreki::TERMS.index(n).even? }
        expect(month[:chuki].transform_keys(&:to_date)).to eq(expected)
        date = range.first
        expect(Qreki.calc_kyureki(date.year, date.month, date.day)).to eq(
          [month[:year], month[:leap], month[:month], 1]
        )
      end
    end
  end
end
