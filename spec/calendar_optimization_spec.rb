# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Calendar boundary calculations" do
  [1600, 1899, 1900, 1950, 1964, 2033, 2097, 2099, 2100, 2399].each do |year|
    it "matches daily solar sectors and independent conjunctions in #{year}" do
      days = Qreki.calendar(year)
      by_month = (1..12).flat_map { |month| Qreki.calendar(year, month).values.map(&:sekki) }
      expected = days.keys.to_h { |d| [d, Qreki.sekki(d.year, d.month, d.day)] }
      expect(days.values.map(&:sekki)).to eq(expected.values)
      expect(by_month).to eq(expected.values)
      expect(Qreki.sekki_list(year)).to eq(expected.reject { |_, term| term.empty? })
      expect(Qreki.sekki_list(year).size).to eq(24)

      days.each do |date, q|
        next unless q.day == 1

        jd = date.jd - 1
        # Start after the crossing; the independent time solver must
        # place the conjunction on the same JST day as the fast path.
        expect(Qreki.calc_saku(jd + 2).floor).to eq(jd), date.to_s
        expect(Qreki.to_date(q.year, q.month, 1, uruu: q.uruu)).to eq(date)
      end
    end
  end

  it "keeps successive mutable records independent" do
    days = Qreki.calendar(2026, 2)
    days.fetch(Date.new(2026, 2, 1)).sekki << "x"
    days.fetch(Date.new(2026, 2, 4)).sekki << "x"
    expect(days.fetch(Date.new(2026, 2, 2)).sekki).to eq("")
    expect(Qreki.sekki_list(2026).fetch(Date.new(2026, 2, 4))).to eq("立春")
  end
end
