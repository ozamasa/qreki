# Qreki

Qreki converts between Gregorian dates and Japanese lunisolar dates.

日本の旧暦、六曜、二十四節気、月齢などを計算する Ruby ライブラリです。
高野英明氏の「旧暦計算サンプルプログラム」（`QREKI.AWK`）を Ruby に移植したものです。
0.1.0 以降は Ruby 3.3 以上が必要です。CI の対象は 3.3、3.4、4.0 です。
旧暦からの逆変換とコマンドライン機能は 0.1.0 で追加しました。
0.2.0 では、旧暦の年・月の取得と、LunarDate による日付演算に対応しました。

[APIリファレンス](https://ozamasa.github.io/qreki/api/) では、各メソッドの引数、戻り値、例外、使用例を日本語で検索できます。

[天文計算の定数と導出式](docs/astronomy.md) では、係数の出典、近似の影響と検証方法を説明しています。[実装中の数値一覧](docs/astronomy-inventory.md) も参照できます。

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

## 月の満ち欠けと旧暦の計算根拠（0.5.0）

```ruby
t = Time.new(2026, 2, 17, 23, 0, 0, "+09:00")
Qreki.moon_phase_times(2026, 2) # 日本時間の Time をキーに新月・上弦・満月・下弦を返す
Qreki.moon_age(t)              # 直前の朔からの日数
Qreki.moon_illumination(t)     # 地心から見た月面の輝面比（0〜1）
Qreki.lunation_length(t)       # この瞬間を含む朔望月の日数
Qreki.next_new_moon(t)         # 指定時刻より後の最初の新月
Qreki.next_full_moon(t)        # 指定時刻より後の最初の満月
Qreki.solar_term_times(2026)   # 日本時間の Time と節気名

info = Qreki.explain(Date.new(2033, 12, 24))
info[:lunar_date].to_s         # => "2033年閏11月3日"
info[:saku]                    # 月初の朔の時刻
info[:next_saku]               # 次の朔の時刻
info[:solstices]               # 月の割り当ての基準になる二つの冬至
info[:months].map { |m| [m[:first_date], m[:month], m[:leap], m[:chuki].values] }
info[:reason]                  # => :first_without_chuki
```

日付を扱う `calc_from_date`、`LunarDate.from_date`、`explain`、`eto`、`kou`、`next_occurrence` では、
Time と DateTime を日本時間に換算してから日付を取り出します。Date はそのまま使います。
`next_occurrence` は日本時間で指定日の翌日から探します。

月相など時刻を扱う計算では、Time と DateTime は時差を含めて扱います。Date は月齢・輝面比・朔望月の長さでは日本時間の正午、
次の新月・満月の探索では午前0時を表します。moon_phase_times の月を省略すると通年分を返します。

冬至を含む月から次の冬至を含む月の直前までが12か月なら、閏月はありません（`:twelve_months`）。
13か月なら最初に中気を含まない月を閏月にします（`:first_without_chuki`）。
中気のある月は `:contains_chuki`、すでに閏月が決まった後の中気のない月は `:leap_already_assigned` です。

## 天文計算を検証する

```ruby
Qreki.delta_t(Date.new(2026, 1, 1)) # 秒。1900〜2099年の範囲外は nil
Qreki.near_midnight(2097, minutes: 5) # 午前0時の前後5分に起きる月相と節気
Qreki.compare_algorithms(2017).select { |row| row[:date_changed] }
```

時刻一覧と near_midnight は `algorithm: :original` でも計算できます。
compare_algorithms は標準方式の年を基準に同じ現象を対応づけ、標準方式から従来方式を引いた秒数を返します。

`ruby -Ilib spec/reference/de440s.rb` で1900〜2099年の月相9,895件と節気4,800件を
[JPL DE440s](https://ssd.jpl.nasa.gov/ftp/eph/planets/bsp/) に基づく照合用データと比較できます。
生成手順は spec/reference/de440s.py にあります。gem の実行時に外部データは不要です。

標準方式の月の光行時間は、観測時の地心月距離を光速度で割って求めます。
[固定方式との比較と1971年の新月の誤差分析](docs/astronomy.md#1971年2月25日の新月) を参照してください。
地球時（TT）での絶対誤差は月相で最大0.87秒、節気で最大2.40秒でした。
日本時間への換算には将来の地球の自転予測も影響します。Skyfield 1.55 のΔTを使った基準時刻とは、
2064年12月の下弦、2074年8月と2097年1月の新月で日付が異なります。
将来の予測の優劣は確定できないため、0.5.0 では従来のΔT近似式を維持しています。

### 計算根拠の再利用

`explain` の戻り値は Hash を継承した `Qreki::Explanation` です。
`info.new_moon`、`info.next_new_moon`、`info.winter_solstices`、`info.principal_terms`、
`info.leap_month`、`info.months`、`info.lunar_date`、`info.reason` でも取得できます。
閏月を決めるときに調べた中気と冬至の時刻を引き継ぎ、残りの中気は説明を求めたときに計算します。
時刻一覧と計算根拠のキャッシュは Fiber ごとに件数を制限し、利用者に返す値は分離しています。

新月・満月の探索では返された Time と同じ瞬間を指定すると次の回へ進みます。
この比較の分解能と、天文現象の予測精度は異なります。

### 高精度計算の範囲と検証

高精度計算の切り替えは日本時間の1900年1月1日午前0時以上、2100年1月1日午前0時未満です。
月の輝面比は1900〜2099年の各月15日正午に Skyfield 1.55 と DE440s で求めた2,400件と照合します。
輝面比を0〜1で表したときの平均絶対差は0.00004461、最大差は0.00022838でした。

0.5.0 の検討時に、当時の固定光行時間で DE440s の月相・節気の地球時を入力し、当時の級数を前後50年にも適用して
目標角度との絶対差を測りました。以下の単位は角秒です。

| 期間 | 月と太陽の黄経差の平均 / 最大 | 太陽視黄経の平均 / 最大 |
|---|---:|---:|
| 1850〜1899 | 0.08566 / 0.52247 | 0.02313 / 0.11742 |
| 1900〜2099 | 0.08722 / 0.45931 | 0.02816 / 0.10066 |
| 2100〜2149 | 0.08022 / 0.58320 | 0.03590 / 0.12479 |

この試算には ΔT の予測誤差や歴史的な暦法による日付の違いは含まれません。
対象期間を広げるには期間外の ΔT モデルと旧暦日付への影響の検証が残ります。

太陽視黄経は VSOP87D の地球黄経の採用閾値を0.005角秒から0.002角秒に下げ、
章動を30項から63項にすると、1900〜2099年の平均絶対差が0.01856角秒に、
地球黄経の全項を使うと0.01665角秒になりました。一方、1850〜1899年はそれぞれ
0.03043、0.03095角秒に増えました。300年分の節気7,200件での角度評価時間は
Ruby 3.4.1 の一回の試測で現行0.248秒、閾値変更0.394秒、全項1.052秒でした。
0.5.0 では現行の係数と適用期間を維持しています。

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
month.rule        # => :no_chuki
```

中気は日本時間の日付で月に割り当てるため、同じ月に2つ入ることもあります。
2033年の通常の11月には小雪と冬至が入り、8月と閏11月には中気がありません。
中気の有無だけでは閏月を判定できません。`rule` は通常月に `:regular`、閏月に `:no_chuki` を返します。
0.3.1 では冬至を基準に閏月を決めるため、0.3.0 の `:leap_november_2033` は廃止しました。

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

## 旧暦の繰り返しと日付演算（0.3.0）

たとえば、旧暦8月15日を毎年の予定にする場合は、旧暦年を指定して新暦の Date を取得します。

```ruby
Qreki.occurrences(8, 15, years: 2026..2027) # => [2026-09-25, 2027-09-15]
Qreki.next_occurrence(8, 15, after: Date.new(2026, 9, 25)) # => 2027-09-15
Qreki.monthly(2033, day: 1).size # => 13
Qreki.monthly(2033, day: 30, missing_day: :last_day) # 各月の最終日
```

- `years:` は旧暦年の範囲または配列です。`next_occurrence` は `after:`（既定は日本時間の今日）より後を探します。指定日の旧暦年から `within:` 年間（既定100年）に見つからなければ nil を返します。
- 年ごとの検索では通常月を探します。`uruu: true` で閏月を指定し、その閏月がない年は `leap_month: :skip`（既定）で除外、`:regular` で通常月を使います。毎月の検索では閏月を含めます。`include_leap: false` で除外できます。
- 30日がない月は `missing_day: :skip`（既定）で除外、`:last_day` で29日に合わせます。

```ruby
birthday = Qreki::LunarDate.new(2033, 11, 1, uruu: true)
birthday.anniversary(2034).to_s # => "2034年11月1日"
birthday.anniversary(2034, leap_month: :skip) # => nil

year = Qreki.lunar_year(2033)
year.select(&:large?).size # => 7
year.find(&:leap?).map(&:to_date) # 閏月の全日を新暦で取得
d = Qreki::LunarDate.new(2033, 1, 1)
(d >> 12).to_s      # => "2033年12月1日"
d.next_year.to_s    # => "2034年1月1日"
d.end_of_year.yday  # => 384
```

`anniversary` は日付演算と同じく、既定で通常月・月末に合わせた LunarDate を返します。除外した場合は nil です。
`next_day(n)`、`next_month(n)`、`next_year(n)` と対応する `prev_*` に整数を指定できます。
`>>` と `<<` は月単位です。複数月の移動では最後にだけ月末を調整します。
`beginning_of_year`、`end_of_year`、`yday`（元日は1）、`days_in_month`、`days_in_year` も利用できます。

## 天文計算（0.4.0）

標準の `:precise` は、1900〜2099年付近で地球の位置に VSOP87D、月の黄経に ELP/MPP02 の主要項を使います。
[astronomia 4.3.1](https://github.com/commenthol/astronomia) から抽出した固定係数を同梱しています（MIT、[LICENSE.txt](LICENSE.txt)参照）。
計算時に外部天体暦ファイルやネット接続は不要です。

[NASAのΔT近似式](https://eclipse.gsfc.nasa.gov/SEhelp/deltatpoly2004.html)を使って力学時に換算し、太陽の光行差と章動の主要項を考慮します。対象期間外の時刻には従来の近似式を使います。朔の時刻、月齢、節気や雑節の日付などが旧版と変わる場合があります。将来のΔTは予測値です。

`Qreki.calc`、`calc_from_date`、`calc_kyureki`、`sekki`、`calc_saku`、`calc_chu` は呼び出しごとに `algorithm: :precise`（既定）と `algorithm: :original` を選べます。`:original` は従来の天文近似式を使います。どちらの方式も同じ置閏規則を使い、特定の日付の補正は行いません。

`calc_saku` は指定時刻以前の朔を、黄経差がゼロを通過する区間に絞って探索します。
春分付近で次の朔を返すことがあった問題を両方式で修正しました。

0.3.1 と1900〜2099年の全日を比較すると、標準方式の旧暦日付は2097年1月13日〜2月11日の30日間で変わります。
2097年1月の朔は日本時間の午前0時に近く、ΔTの予測次第で日付が変わります。
二十四節気では1950年の大寒が1月20日、1964年の白露が9月7日になります。

## 計算の基準

- 日本標準時での近似計算です。深夜に起きる天文現象では日付がずれることがあります。
  旧暦の歴史的な復元や祝日の判定を目的とするものではありません。
- 冬至を含む月を11月とし、次の冬至を含む月の直前までが13か月なら、最初に中気を含まない月を閏月にします。
  12か月なら閏月は設けません。[旧暦2033年問題](https://www.nao.ac.jp/news/blog/2023/20230829-koyomi.html)では、この規則から閏11月になります。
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

2017年2月の朔は、既定の計算で26日23時58分ごろです。0.3.0 で固定していた
[国立天文台の暦要項](https://eco.mtk.nao.ac.jp/koyomi/yoko/2017/rekiyou173.html)の分単位の値を外したため、朔の時刻と月齢が変わります。
`:original` では朔が27日午前0時を過ぎ、0.3.0 と比べて2月26日〜3月27日の旧暦日付も変わります。

- 通常のテストでは、国立天文台「暦要項」の[朔弦望](https://eco.mtk.nao.ac.jp/koyomi/yoko/2026/rekiyou263.html)から抽出した2010〜2027年の朔・望の日付を照合します。同期間の[二十四節気](https://eco.mtk.nao.ac.jp/koyomi/yoko/2026/rekiyou262.html)も検証します。朔223件と節気432件の時刻は、従来方式と比較して平均絶対誤差が半分未満になることを検査します。
- CI の reference ジョブでは、1960年1月28日〜2050年1月22日の32,868日について、旧暦の年・月・日と閏月の区別を [when_exe 0.5.0](https://rubygems.org/gems/when_exe/versions/0.5.0) の Japanese と [.NET JapaneseLunisolarCalendar](https://learn.microsoft.com/dotnet/api/system.globalization.japaneselunisolarcalendar) の両方と比較します。これらは利用時の依存関係には含めません。

- 参考として1900〜2099年の73,049日を when_exe 0.5.0 と比較すると、1947年、2051年、2074年、2097年に計148日の差があります。どちらの方式が正しいかは未確定です。比較範囲全体の精度を保証するものではありません。

## 計算の高速化（0.4.1）

冬至を含む月の間では、月初から30日後の日本時間午前0時に太陽と月の黄経差を調べ、ひと月が29日か30日かを判定します。
`calendar` と `sekki_list` は節気の切り替わる日を絞り込み、候補日の前後を0.4.0と同じ黄経式で確認します。
朔の時刻を返す `calc_saku` の探索方式と天文計算の係数は変えていません。

## 計算速度の測定

`ruby -Ilib benchmark/astronomy.rb` で初回変換、月間・年間カレンダー、朔、節気の時刻と年間一覧、月齢、逆変換を測定します。
各測定はキャッシュを分け、初回を除いた7回の中央値を表示します。朔は連続する100日と32日おきの100回を区別します。

## Development

    bundle install
    bundle exec rake

国立天文台の照合データを更新する場合は、`ruby spec/reference/naoj.rb > /tmp/naoj.txt` で再取得し、
`spec/reference/naoj.txt` との差分を確認してから置き換えます。CI は保存済みの値で検査します。

二十四節気は `ruby spec/reference/naoj.rb terms` で再取得できます。
`ruby -Ilib benchmark/calendar.rb` で一括計算と逆変換の時間を測定できます。
`gem install when_exe -v 0.5.0` の後、`ruby -Ilib spec/reference/survey.rb 1900 2099` で差分一覧を出力できます。

### APIリファレンス

Ruby 3.4 で `gem install yard -v 0.9.47` を実行し、リポジトリのルートから
`ruby script/api.rb` を実行すると、公開APIとコメントを照合して `doc/api/index.html` を生成します。
公開用の使用例は生成時に実行されます。CI の documentation ジョブでも同じ検査を行います。
GitHub Pages では gh-pages ブランチの `api/index.html` に生成結果を配置します。

## Contributing

1. Fork it
2. Create your feature branch (`git checkout -b my-new-feature`)
3. Commit your changes (`git commit -am 'Add some feature'`)
4. Push to the branch (`git push origin my-new-feature`)
5. Create new Pull Request
