require "spec_helper"
require "open3"
require "rbconfig"

RSpec.describe Qreki do
  # https://eco.mtk.nao.ac.jp/koyomi/wiki/C2C0B1A2C2C0CDDBCEF12F2033C7AFCCE4C2EA.html
  it "places the leap month after month 11 in 2033" do
    starts = %w[2033-07-26 2033-08-25 2033-09-23 2033-10-23 2033-11-22 2033-12-22 2034-01-20 2034-02-19]
    starts.zip([7, 8, 9, 10, 11, 11, 12, 1]).each do |iso, month|
      date = Date.iso8601(iso)
      leap = iso == "2033-12-22"
      year = month == 1 ? 2034 : 2033
      expect(Qreki.calc_from_date(date)).to have_attributes(year: year, month: month, day: 1, uruu: leap)
      expect(Qreki.to_date(year, month, 1, uruu: leap)).to eq(date)
    end
    expect(Qreki.to_date(2033, 8, 15)).to eq(Date.new(2033, 9, 8))
    expect { Qreki.to_date(2033, 7, 1, uruu: true) }.to raise_error(ArgumentError)
  end

  it "distinguishes the last day of a regular month from the following leap month" do
    expect(Qreki.to_date(2033, 11, 30)).to eq(Date.new(2033, 12, 21))
    expect(Qreki.to_date(2033, 11, 29, uruu: true)).to eq(Date.new(2034, 1, 19))
    expect { Qreki.to_date(2033, 11, 30, uruu: true) }.to raise_error(ArgumentError)
    expect(Qreki.to_date(2033, 12, 30)).to eq(Date.new(2034, 2, 18))
  end

  it "rejects invalid lunar components without normalizing to a different date" do
    [[2026, 0, 1], [2026, 1, 0], [2026, 1, 31], ["2026", 1, 1]].each do |args|
      expect { Qreki.to_date(*args) }.to raise_error(ArgumentError)
    end
    expect { Qreki.to_date(2025, 6, 1, uruu: "false") }.to raise_error(ArgumentError)
  end

  it "handles leap months, short months and invalid input" do
    expect(Qreki.to_date(2025, 6, 1, uruu: true)).to eq(Date.new(2025, 7, 25))
    expect { Qreki.to_date(2025, 12, 30) }.to raise_error(ArgumentError)
    expect { Qreki.to_date(2026, 13, 1) }.to raise_error(ArgumentError)
    expect { Qreki.calendar(2026, -1) }.to raise_error(ArgumentError)
  end

  it "returns dated lunar records including traditional month names" do
    expect(Qreki.calendar(2024).size).to eq(366)
    feb = Qreki.calendar(2026, 2)
    expect(feb.size).to eq(28)
    expect(feb.fetch(Date.new(2026, 2, 17)).month_name).to eq("睦月")
  end

  # https://eco.mtk.nao.ac.jp/koyomi/yoko/2026/rekiyou262.html
  it "returns solar terms and seasonal events in JST" do
    terms = Qreki.sekki_list(2026)
    expect(terms.keys.map { |d| d.strftime("%m%d") }).to eq(
      %w[0105 0120 0204 0219 0305 0320 0405 0420 0505 0521 0606 0621
         0707 0723 0807 0823 0907 0923 1008 1023 1107 1122 1207 1222]
    )
    expect(terms.values).to eq(%w[小寒 大寒 立春 雨水 啓蟄 春分 清明 穀雨 立夏 小満 芒種 夏至
                                  小暑 大暑 立秋 処暑 白露 秋分 寒露 霜降 立冬 小雪 大雪 冬至])
    expect(Qreki.zassetsu(2026)).to include(Date.new(2026, 2, 3) => "節分",
      Date.new(2026, 5, 2) => "八十八夜", Date.new(2026, 7, 20) => "夏土用入り")
  end

  # https://eco.mtk.nao.ac.jp/koyomi/yoko/2026/rekiyou263.html
  it "matches new and full moons and uses noon for age" do
    phases = Qreki.moon_phases(2026)
    expect(phases.keys.map { |d| d.strftime("%m%d") }).to eq(
      %w[0103 0119 0202 0217 0303 0319 0402 0417 0502 0517 0531 0615 0630
         0714 0729 0813 0828 0911 0927 1011 1026 1109 1124 1209 1224]
    )
    expect(phases.values).to eq(%w[満月 新月] * 12 + ["満月"])
    expect(Qreki.moon_phases(2026, 5).size).to eq(3)
    expect(Qreki.moon_age(Date.new(2026, 2, 17))).to be > 29
    expect(Qreki.moon_age(Date.new(2026, 2, 18))).to be_within(0.01).of(0.625)
  end

  it "changes the sexagenary year and first microseason at Risshun" do
    spring = Date.new(2026, 2, 4)
    expect(Qreki.eto(spring - 1)[:year]).to eq("乙巳")
    expect(Qreki.eto(spring)).to eq(year: "丙午", month: "庚寅", day: "己酉")
    expect(Qreki.kou(spring)).to eq("東風解凍")
    expect((spring...spring.next_year).map { |d| Qreki.kou(d) }.uniq.size).to eq(72)
  end

  it "converts both ways on the command line with and without the leap flag" do
    command = [RbConfig.ruby, "-Ilib", "exe/qreki"]
    expect(Open3.capture3(*command, "2033-12-22").first).to include("閏11月1日")
    expect(Open3.capture3(*command, "--lunar", "2033-11-01", "--leap").first.strip).to eq("2033-12-22")
    output, error, status = Open3.capture3(*command, "--lunar", "2033-11-01")
    expect([output.strip, error, status.exitstatus]).to eq(["2033-11-22", "", 0])
  end

  it "reports invalid CLI input without printing a date or a backtrace" do
    command = [RbConfig.ruby, "-Ilib", "exe/qreki"]
    [%w[2026-02-30], %w[--lunar], %w[--lunar 2033-07-01 --leap], %w[2026-01-01 --leap]].each do |args|
      output, error, status = Open3.capture3(*command, *args)
      expect(status.exitstatus).to eq(1)
      expect(output).to be_empty
      expect(error).to include("Usage: qreki")
      expect(error).not_to include("exe/qreki:")
    end
  end

  it "keeps Gregorian leap days and December within the requested month" do
    february = Qreki.calendar(2024, 2)
    expect(february.keys).to eq((Date.new(2024, 2, 1)..Date.new(2024, 2, 29)).to_a)
    expect(Qreki.calendar(2026, 12).keys.last).to eq(Date.new(2026, 12, 31))
    expect(Qreki.moon_phases(2026, 12)).to eq(
      Date.new(2026, 12, 9) => "新月", Date.new(2026, 12, 24) => "満月"
    )
  end

  it "resets noon moon age on the day of a morning conjunction" do
    # NAOJ: 2026-01-19 04:52 JST
    date = Date.new(2026, 1, 19)
    expect(Qreki.moon_age(date - 1)).to be > 28
    expect(Qreki.moon_age(date)).to be_within(0.01).of(428.0 / 1440)
    expect(Qreki.moon_age(date + 1) - Qreki.moon_age(date)).to be_within(0.00001).of(1)
  end
end
