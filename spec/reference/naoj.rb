# frozen_string_literal: true

# Run manually to refresh the checked-in NAOJ 朔弦望 data. Review before committing.
require "open-uri"

rows = (2010..2027).flat_map do |year|
  url = "https://eco.mtk.nao.ac.jp/koyomi/yoko/#{year}/rekiyou#{year % 100}3.html"
  html = URI.open(url, &:read).force_encoding("Windows-31J").encode("UTF-8")
  text = html.gsub(/<[^>]+>/, " ").gsub(/\s+/, " ")
  events = text.scan(/(朔|望) (\d+)月(\d+)日 (\d+)時(\d+)分/)
  abort "Unexpected event count at #{url}" unless (24..25).cover?(events.size)

  events.map do |phase, m, d, h, min|
    format("%d-%02d-%02d %02d:%02d %s", year, m.to_i, d.to_i, h.to_i, min.to_i, phase)
  end
end
puts rows
