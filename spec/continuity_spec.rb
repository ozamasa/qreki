require "spec_helper"

RSpec.describe "Lunar calendar continuity" do
  # Run the full scan once per CI matrix. Keep local runs short by default.
  years = ENV["QREKI_FULL_SCAN"] == "1" ? (1960..2049) : [1998, 2025, 2033, 2034]
  years.each do |year|
    it "preserves month order and round trips every date in #{year}" do
      first = Date.new(year, 1, 1)
      previous = Qreki.calc_from_date(first - 1)
      calendar = Qreki.calendar(year)
      first.upto(Date.new(year, 12, 31)) do |date|
        q = Qreki.calc_from_date(date)
        batch = calendar.fetch(date)
        expect([batch.year, batch.month, batch.uruu, batch.day, batch.rokuyou, batch.sekki])
          .to eq([q.year, q.month, q.uruu, q.day, q.rokuyou, q.sekki]), date.to_s
        expect(q.day).to be_between(1, 30), date.to_s
        expected = [previous.year, previous.month, previous.uruu, previous.day + 1]
        if q.day == 1
          expect(previous.day).to be_between(29, 30), date.to_s
          expected = if q.uruu
                       expect(previous.uruu).to be(false), date.to_s
                       [previous.year, previous.month, true, 1]
                     elsif previous.month == 12
                       [previous.year + 1, 1, false, 1]
                     else
                       [previous.year, previous.month + 1, false, 1]
                     end
        end
        expect([q.year, q.month, q.uruu, q.day]).to eq(expected), date.to_s
        expect(Qreki.to_date(q.year, q.month, q.day, uruu: q.uruu)).to eq(date)
        previous = q
      end
    end
  end
end
