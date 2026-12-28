# frozen_string_literal: true

require "ripper"
$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "qreki"

root = File.expand_path("..", __dir__)
output = +<<~DOC
  # 天文計算の数値一覧

  [出典・数式・単位・採用理由](astronomy.md) と併読してください。
  `ruby script/astronomy_inventory.rb --write` で再生成します。
  数値を含む式を出現順に掲げ、符号と演算順を保存しています。
  配列の添字、探索の上限やキャッシュ容量など、物理定数以外も検査対象に含めます。
  文字列とコメント中の数字は対象外です。係数表は別途全要素を再生成して照合します。

  ## 採用した係数表

  | 名前 | 項数（次数順） | 数値の個数 |
  |---|---|---:|
DOC
a = Qreki::Astronomy
total = 0
%i[EARTH_LONGITUDE EARTH_RADIUS MOON_MEAN MOON_LONGITUDE MOON_LATITUDE MOON_DISTANCE NUTATION].each do |name|
  table = a.const_get(name)
  sizes = table.first.is_a?(Array) && table.first.first.is_a?(Array) ? table.map(&:size) : [table.size]
  total += table.flatten.size
  output << "| [#{name}](../lib/qreki/coefficients.rb) | #{sizes.join(' / ')} | #{table.flatten.size} |\n"
end
output << "\n合計 #{total} 個。\n"

%w[qreki/astronomy.rb qreki.rb qreki/calendar.rb qreki/lunar.rb qreki/recurrence.rb].each do |file|
  source = File.read(File.join(root, "lib", file))
  tokens = Ripper.lex(source)
  numbers = tokens.select { |_, type, _, _| %i[on_int on_float on_rational on_imaginary].include?(type) }
  lines = numbers.map { |pos, *| pos.first }.uniq
  output << "\n## [#{file}](../lib/#{file}) の数値 #{numbers.size} 個（重複を含む）\n"
  group = nil
  printed = nil
  source.each_line.with_index(1) do |line, index|
    group = $1 if line =~ /^\s*def (?:self\.)?([^\s(]+)/
    group = "定数定義" if line =~ /^\s*[A-Z][A-Z_0-9]+ = /
    next unless lines.include?(index)

    if printed != group
      output << "\n```\n" if printed
      output << "\n### `#{group}`\n\n```ruby\n"
      printed = group
    end
    output << line.strip << "\n"
  end
  output << "```\n" if printed
end
path = File.join(root, "docs", "astronomy-inventory.md")
if ARGV == ["--write"]
  File.write(path, output)
else
  abort "Astronomical numeric inventory changed. Review the source and docs before regenerating." unless File.read(path) == output
  puts "Verified numeric inventory."
end
