require "spec_helper"

RSpec.describe Qreki::LunarDate do
  let(:last) { described_class.new(2033, 11, 30) }
  let(:leap) { described_class.new(2033, 11, 1, uruu: true) }

  it "round trips Gregorian dates and Japanese text including leap months" do
    expect(described_class.from_date(Date.new(2033, 12, 22))).to eq(leap)
    expect(leap.to_s).to eq("2033年閏11月1日")
    expect(leap.strftime("%Y年%L%m月%d日 %%")).to eq("2033年閏11月01日 %")
    expect(leap.month_name).to eq("霜月")
    expect(leap).to be_uruu
    expect(described_class.parse(leap.to_s)).to eq(leap)
    expect(described_class.parse("2026年01月01日").strftime("%L%m%d")).to eq("0101")
    expect(described_class.parse(last.to_s)).to eq(last)
  end

  it "rejects invalid dates and trailing text" do
    expect(Qreki.valid_date?(2033, 11, 30)).to be(true)
    expect(Qreki.valid_date?(2033, 11, 30, uruu: true)).to be(false)
    expect(Qreki.valid_date?(2026, 1, 1, uruu: true)).to be(false)
    expect(Qreki.valid_date?(2026, 0, 1)).to be(false)
    ["2033年閏11月30日", "2026年1月1日x", "2026-01-01"].each do |text|
      expect { described_class.parse(text) }.to raise_error(ArgumentError)
    end
    expect { last + 1.5 }.to raise_error(TypeError)
    expect { last - "1" }.to raise_error(TypeError)
  end

  it "uses the JST civil day regardless of the system timezone" do
    allow(Time).to receive(:now).and_return(Time.utc(2026, 2, 16, 15))
    expect(described_class.today.to_s).to eq("2026年1月1日")
  end

  it "orders, hashes and enumerates across the leap month" do
    expect([leap, last].sort).to eq([last, leap])
    expect([leap, last + 1].uniq.size).to eq(1)
    expect((last..leap).to_a).to eq([last, leap])
    expect(last.next_day).to eq(leap)
    expect(leap.prev_day).to eq(last)
    expect(leap - 1).to eq(last)
    expect(last - leap).to eq(-1)
    expect(last <=> last.to_date).to be_nil
  end

  it "counts the leap month and clamps the day at the destination" do
    expect(last.next_month.to_s).to eq("2033年閏11月29日")
    expect(last.next_month).to eq(leap.end_of_month)
    expect(leap.prev_month).to eq(last.beginning_of_month)
    expect(leap.next_month.to_s).to eq("2033年12月1日")
    expect(leap.next_year.to_s).to eq("2034年11月1日")
    expect(leap.prev_year.to_s).to eq("2032年11月1日")
    expect(leap.next_month.next_month.to_s).to eq("2034年1月1日")
  end
end

RSpec.describe Qreki::LunarMonth do
  it "reports the two principal terms and uses the same rule for all leap months" do
    regular = Qreki.lunar_month(2033, 11)
    leap = Qreki.lunar_month(2033, 11, uruu: true)
    expect(regular).to be_large
    expect(regular.chuki).to eq(Date.new(2033, 11, 22) => "小雪", Date.new(2033, 12, 21) => "冬至")
    expect(regular.next_saku).to eq(leap.saku)
    expect(leap).to be_small
    expect(leap.chuki).to be_empty
    expect(leap.rule).to eq(:no_chuki)
    expect(regular.rule).to eq(:regular)
    expect(leap.last_date).to eq(Date.new(2034, 1, 19))
    expect(Qreki.lunar_month(2033, 8)).not_to be_leap
    expect(Qreki.lunar_month(2025, 6, uruu: true).rule).to eq(:no_chuki)
    expect { Qreki.lunar_month(2026, 1, uruu: true) }.to raise_error(ArgumentError)
  end

  it "approximates NAOJ 2026 朔弦望 in JST" do
    month = Qreki.lunar_month(2026, 1)
    expect(month.rule).to eq(:regular)
    expect(month.saku.utc_offset).to eq(32_400)
    expect(month.saku).to be_within(300).of(Time.new(2026, 2, 17, 21, 1, 0, "+09:00"))
    expect(month.next_saku).to be_within(300).of(Time.new(2026, 3, 19, 10, 23, 0, "+09:00"))
  end
end

RSpec.describe Qreki::LunarYear do
  it "counts the lunar year across Gregorian year boundaries" do
    year = Qreki.lunar_year(2033)
    expect(year.months.size).to eq(13)
    expect(year.leap_month).to eq(11)
    expect(year.last_date).to eq(Date.new(2034, 2, 18))
    expect(Qreki.lunar_year(2026).leap_month).to be_nil
  end

  it "partitions years into continuous months starting on conjunction days" do
    years = ENV["QREKI_FULL_SCAN"] == "1" ? (1960..2049) : [2025, 2026, 2033, 2034]
    years.each do |y|
      year = Qreki.lunar_year(y)
      expect(year.months.size).to eq(year.leap? ? 13 : 12)
      expect(year.months.sum(&:days)).to eq(year.days)
      cursor = year.first_date
      year.months.each do |month|
        expect(month.first_date).to eq(cursor)
        expect(month.saku.to_date).to eq(cursor)
        expect(month.chuki).to be_empty if month.leap?
        cursor = month.last_date + 1
        expect(month.next_saku.to_date).to eq(cursor)
      end
      expect(cursor).to eq(year.last_date + 1)
    end
  end
end
