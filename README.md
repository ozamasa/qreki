# Qreki

Qreki converts between Gregorian dates and Japanese lunisolar dates.

日本の旧暦、六曜、二十四節気、月齢などを計算する Ruby ライブラリです。
高野英明氏の「旧暦計算サンプルプログラム」（`QREKI.AWK`）を Ruby に移植したものです。
0.1.0 以降は Ruby 3.3 以上が必要です。CI の対象は 3.3、3.4、4.0 です。
旧暦からの逆変換とコマンドライン機能は 0.1.0 で追加しました。
0.2.0 では、旧暦の年・月の取得と、LunarDate による日付演算に対応しました。

## ブラウザで試す

[月とこよみを開く](https://ozamasa.github.io/qreki/) · [Rubyで試す](https://ozamasa.github.io/qreki/#lab)

日付を選んで旧暦や月齢を調べたり、十五夜と満月の日を比べたりできます。
「Rubyで試す」では、Rubyをインストールせずに、選んだ日のコードを編集して実行できます。

## Installation

Add this line to your application's Gemfile:

    gem 'qreki'

And then execute:

    $ bundle

Or install it yourself as:

    $ gem install qreki

## Usage

    >> require 'qreki'

Calc qreki "旧暦" as:

    >> qreki = Qreki.calc(2013,11,7)
    >> qreki.year    # 2013
    >> qreki.uruu    # false
    >> qreki.month   # 10
    >> qreki.day     # 5
    >> qreki.rokuyou # "友引"
    >> qreki.sekki   # "立冬"

Calc shunbun "春分の日" as:

    >> sreki = Qreki.shunbun(2014)
    >> sreki.year    # 2014
    >> sreki.month   # 3
    >> sreki.day     # 21

Calc shuubun "秋分の日" as:

    >> sreki = Qreki.shuubun(2014)
    >> sreki.year    # 2014
    >> sreki.month   # 9
    >> sreki.day     # 23

You can also pass a Ruby Date or request just the rokuyou:

    Qreki.calc_from_date(Date.new(2013, 11, 7)).sekki # => "立冬"
    Qreki.rokuyou(2013, 11, 7)                       # => "友引"

## 旧暦から新暦への変換

```ruby
require "qreki"

Qreki.to_date(2026, 8, 15)              # => 2026-09-25（十五夜）
Qreki.to_date(2033, 11, 1)              # => 2033-11-22
Qreki.to_date(2033, 11, 1, uruu: true)  # => 2033-12-22
```

平月が既定です。存在しない閏月や小の月の30日には ArgumentError が発生します。

## 暦をまとめて取得する

```ruby
date = Date.new(2026, 2, 4)
Qreki.calendar(2026, 2)[date].rokuyou  # 2月の各日の旧暦から六曜を参照
Qreki.calendar(2026).size              # => 365
Qreki.calc(2026, 2, 17).month_name     # => "睦月"
Qreki.sekki_list(2026)[date]           # => "立春"
Qreki.kou(date)                        # => "東風解凍"
Qreki.zassetsu(2026)[date - 1]         # => "節分"
Qreki.eto(date)                        # => {year: "丙午", month: "庚寅", day: "己酉"}
Qreki.moon_phases(2026, 2)[date + 13]  # => "新月"
Qreki.moon_age(Date.new(2026, 2, 18)).round(2) # 日本時間の正午の月齢
```

一覧は新暦の Date をキーにした Hash です。calendar は各日の旧暦オブジェクトを、
sekki_list、zassetsu、moon_phases は該当日の名称を返します。
calendar と moon_phases は月を省略すると通年分を返します。
雑節には節分、彼岸入り・明け、土用入り、八十八夜、入梅、半夏生、二百十日、二百二十日を含みます。

## 旧暦の年と月

`calendar` は新暦の期間を指定します。旧暦の元日から大晦日までを扱う場合は
`lunar_year` を使います。境界日の `first_date` と `last_date` は新暦の Date で、両端を含みます。

```ruby
year = Qreki.lunar_year(2033)
year.months.size  # => 13（閏月を含む LunarMonth の配列）
year.days         # 旧暦年の日数
year.leap?        # => true
year.leap_month   # => 11（平年は nil）
year.last_date    # => 2034-02-18

month = Qreki.lunar_month(2033, 11, uruu: true)
month.first_date  # => 2033-12-22
month.last_date   # => 2034-01-19
month.days        # => 29
month.small?      # => true（小の月は29日、大の月は30日）
month.large?      # => false
month.leap?       # => true
month.saku        # この月の朔の推算時刻（Time、+09:00）
month.next_saku   # 翌月の朔の推算時刻
month.chuki       # => {}（新暦の Date をキー、中気の名前を値とする Hash）
month.rule        # => :leap_november_2033
```

中気は日本時間の日付で月に割り当てるため、同じ月に2つ入ることもあります。
2033年の通常の11月には小雪と冬至が入り、8月と閏11月には中気がありません。
中気の有無だけでは閏月を判定できません。`rule` は2033年の8月から閏11月までを
`:leap_november_2033`、それ以外の閏月を `:no_chuki`、通常月を `:regular` として区別します。

## 旧暦の日付と演算

```ruby
date = Qreki::LunarDate.new(2033, 11, 30)
date.next_day.to_s       # => "2033年閏11月1日"
date.next_month.to_s     # => "2033年閏11月29日"
date.beginning_of_month  # 旧暦11月1日
date.end_of_month        # 旧暦11月30日
leap = Qreki::LunarDate.parse("2033年閏11月1日")
leap.to_date             # => 2033-12-22
leap - date              # => 1
date + 1 == leap         # => true
leap.uruu?               # => true
leap.month_name          # => "霜月"
leap.strftime("%Y年%L%m月%d日") # => "2033年閏11月01日"
Qreki.valid_date?(2033, 11, 30, uruu: true) # => false
```

`LunarDate.today` は日本時間の今日、`LunarDate.from_date(date)` は新暦の日付から生成します。
`year`、`month`、`day` は旧暦の整数です。比較・ソート、整数日数の加減算、
`next_day` / `prev_day`、`next_month` / `prev_month`、`next_year` / `prev_year` に対応します。
月の移動では閏月も1か月と数え、年の移動で同じ閏月がなければ同じ番号の通常月を使います。
移動先に30日がない場合は29日になります。

`parse` は「年・月・日」の日本語表記（閏、月日のゼロ埋めは任意）を受け付けます。
不正な表記や存在しない日付では ArgumentError が発生します。
`strftime` は旧暦専用で、%Y（年）、%L（閏または空文字）、%m（月）、%d（日）、%%（%）に対応します。

## 計算の基準

- 日本標準時での近似計算です。深夜に起きる天文現象では日付がずれることがあります。
  旧暦の歴史的な復元や祝日の判定を目的とするものではありません。
- [旧暦2033年問題](https://eco.mtk.nao.ac.jp/koyomi/wiki/C2C0B1A2C2C0CDDBCEF12F2033C7AFCCE4C2EA.html)
  には日本カレンダー暦文化振興協会が推奨する閏11月案を採用し、
  2033年8月25日から12月21日までの月番号を補正します。
- 年干支は立春、月干支は節入りの当日に切り替えます。日干支は2000年1月7日を甲子とします。
  七十二候は立春から太陽黄経5度ごとに区切り、切り替わる日から新しい候を返します。
- 月齢は直前の朔から正午までの日数です。夕方や夜の新月当日は、正午の月齢が約29日になることがあります。

## コマンドライン

```sh
qreki                              # 日本時間の今日
qreki 2033-12-22                   # 2033-12-22 旧暦 2033年閏11月1日 大安 乃東生
qreki --lunar 2033-11-01 --leap    # 2033-12-22
```

開発中はリポジトリのルートで `ruby -Ilib exe/qreki 2033-12-22` のように実行できます。

## 外部資料との照合

2017年2月の朔は、近似計算では27日0時0分35秒となり、日付が変わります。
この朔に限り[国立天文台の暦要項](https://eco.mtk.nao.ac.jp/koyomi/yoko/2017/rekiyou173.html)の
26日23時58分（日本時間、分単位）を採用します。0.2.0 と比べて、2月26日〜3月27日の旧暦日付が変わります。

- 通常のテストでは、国立天文台「暦要項」の[朔弦望](https://eco.mtk.nao.ac.jp/koyomi/yoko/2026/rekiyou263.html)から抽出した2010〜2027年の朔・望の日付を照合します。朔の推算時刻は公表値との差が5分以内かも検査します。
- CI の reference ジョブでは、1990〜2040年の全日について、旧暦の年・月・日と閏月の区別を [when_exe 0.5.0](https://rubygems.org/gems/when_exe/versions/0.5.0) の Japanese と [.NET JapaneseLunisolarCalendar](https://learn.microsoft.com/dotnet/api/system.globalization.japaneselunisolarcalendar) の両方と比較します。これらは利用時の依存関係には含めません。

## Development

    bundle install
    bundle exec rake

国立天文台の照合データを更新する場合は、`ruby spec/reference/naoj.rb > /tmp/naoj.txt` で再取得し、
`spec/reference/naoj.txt` との差分を確認してから置き換えます。CI は保存済みの値で検査します。

## Contributing

1. Fork it
2. Create your feature branch (`git checkout -b my-new-feature`)
3. Commit your changes (`git commit -am 'Add some feature'`)
4. Push to the branch (`git push origin my-new-feature`)
5. Create new Pull Request
