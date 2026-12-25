# Qreki

Qreki converts between Gregorian dates and Japanese lunisolar dates.

日本の旧暦、六曜、二十四節気、月齢などを計算する Ruby ライブラリです。
0.1.0 以降は Ruby 3.3 以上が必要です。CI の対象は 3.3、3.4、4.0 です。
旧暦からの逆変換とコマンドライン機能は 0.1.0 で追加しました。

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

## Development

    bundle install
    bundle exec rake

## Contributing

1. Fork it
2. Create your feature branch (`git checkout -b my-new-feature`)
3. Commit your changes (`git commit -am 'Add some feature'`)
4. Push to the branch (`git push origin my-new-feature`)
5. Create new Pull Request
