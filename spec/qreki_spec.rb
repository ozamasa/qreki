# encoding: utf-8
require 'spec_helper'
require 'qreki'

describe Qreki do
  it "should calc eql 2013,11,1 => 2013,false,9,28 赤口" do
    @q = Qreki.calc(2013,11,1)
    expect(@q.year).to    eql 2013
    expect(@q.uruu).to    eql false
    expect(@q.month).to   eql 9
    expect(@q.day).to     eql 28
    expect(@q.rokuyou).to eql "赤口"
    expect(@q.sekki).to   eql ""
  end

  it "should calc eql 2014,11,1 => 2014,true, 9,9 大安" do
    @q = Qreki.calc(2014,11,1)
    expect(@q.year).to    eql 2014
    expect(@q.uruu).to    eql true
    expect(@q.month).to   eql 9
    expect(@q.day).to     eql 9
    expect(@q.rokuyou).to eql "大安"
    expect(@q.sekki).to   eql ""
  end

  it "should calc eql 2014,3,30 => 2014,false,2,30" do
    @q = Qreki.calc(2014,3,30)  # => 2014,false,2,30
    expect(@q.year).to    eql 2014
    expect(@q.uruu).to    eql false
    expect(@q.month).to   eql 2
    expect(@q.day).to     eql 30
    expect(@q.rokuyou).to eql "先勝"
    expect(@q.sekki).to   eql ""
  end

  it "should calc_from_date eql 2013,11,7 => 2013,false,10,5" do
    @q = Qreki.calc_from_date(Date.new(2013,11,7))
    expect(@q.year).to  eql 2013
    expect(@q.uruu).to  eql false
    expect(@q.month).to eql 10
    expect(@q.day).to   eql 5
    expect(@q.rokuyou).to eql "友引"
    expect(@q.sekki).to   eql "立冬"
  end


  it "should shunbun eql 2014 => 2014,3,21" do
    @q = Qreki.shunbun(2014)  # => 2014,3,21
    expect(@q.year).to    eql 2014
    expect(@q.month).to   eql 3
    expect(@q.day).to     eql 21
  end

  it "should shunbun eql 2030 => 2030,3,20" do
    @q = Qreki.shunbun(2030)  # => 2030,3,20
    expect(@q.year).to    eql 2030
    expect(@q.month).to   eql 3
    expect(@q.day).to     eql 20
  end


  it "should shuubun eql 2014 => 2014,9,23" do
    @q = Qreki.shuubun(2014)  # => 2014,9,23
    expect(@q.year).to    eql 2014
    expect(@q.month).to   eql 9
    expect(@q.day).to     eql 23
  end

  it "should shuubun eql 2030 => 2030,9,23" do
    @q = Qreki.shuubun(2030)  # => 2030,9,23
    expect(@q.year).to    eql 2030
    expect(@q.month).to   eql 9
    expect(@q.day).to     eql 23
  end

  it "calculates the lunar date only once, including rokuyou" do
    expect(Qreki).to receive(:calc_kyureki).once.and_call_original
    expect(Qreki.calc(2025, 7, 25)).to have_attributes(
      year: 2025, uruu: true, month: 6, day: 1, rokuyou: "赤口"
    )
  end

  it "changes year on lunar New Year" do
    expect(Qreki.calc(2026, 2, 16)).to have_attributes(year: 2025, month: 12, day: 29)
    expect(Qreki.calc(2026, 2, 17)).to have_attributes(year: 2026, month: 1, day: 1)
    expect(Qreki.rokuyou(2026, 2, 17)).to eq("先勝")
  end

  # https://www.town.setouchi.lg.jp/lunarcal/lunar_calendar.php?month=06&year=2025
  it "keeps the correct lunar month through the summer solstice" do
    expect(Qreki.calc(2025, 6, 21)).to have_attributes(month: 5, day: 26, sekki: "夏至")
    expect(Qreki.calc(2025, 9, 23)).to have_attributes(month: 8, day: 2)
  end

  it "advances one day at a time across 2025 lunar months" do
    previous = Qreki.calc(2024, 12, 31)
    Date.new(2025, 1, 1).upto(Date.new(2025, 12, 31)) do |date|
      current = Qreki.calc_from_date(date)
      expect(current.day).to be_between(1, 30), date.to_s
      if current.day == 1
        expect(previous.day).to be_between(29, 30), date.to_s
      else
        expect(current.day).to eq(previous.day + 1), date.to_s
      end
      previous = current
    end
  end
end
