# 天文計算の数値一覧

[出典・数式・単位・採用理由](astronomy.md) と併読してください。
`ruby script/astronomy_inventory.rb --write` で再生成します。
数値を含む式を出現順に掲げ、符号と演算順を保存しています。
配列の添字、探索の上限やキャッシュ容量など、物理定数以外も検査対象に含めます。
文字列とコメント中の数字は対象外です。係数表は別途全要素を再生成して照合します。

## 採用した係数表

| 名前 | 項数（次数順） | 数値の個数 |
|---|---|---:|
| [EARTH_LONGITUDE](../lib/qreki/coefficients.rb) | 160 / 15 / 3 | 534 |
| [EARTH_RADIUS](../lib/qreki/coefficients.rb) | 6 / 1 | 21 |
| [MOON_MEAN](../lib/qreki/coefficients.rb) | 5 | 5 |
| [MOON_LONGITUDE](../lib/qreki/coefficients.rb) | 465 / 23 | 2928 |
| [MOON_LATITUDE](../lib/qreki/coefficients.rb) | 26 | 156 |
| [MOON_DISTANCE](../lib/qreki/coefficients.rb) | 32 | 192 |
| [NUTATION](../lib/qreki/coefficients.rb) | 30 | 210 |

合計 4046 個。

## [qreki/astronomy.rb](../lib/qreki/astronomy.rb) の数値 146 個（重複を含む）

### `delta_t`

```ruby
when 1900...1920
t = year - 1900
-2.79 + 1.494119*t - 0.0598939*t**2 + 0.0061966*t**3 - 0.000197*t**4
when 1920...1941
t = year - 1920
21.20 + 0.84493*t - 0.076100*t**2 + 0.0020936*t**3
when 1941...1961
t = year - 1950
29.07 + 0.407*t - t**2/233.0 + t**3/2547.0
when 1961...1986
t = year - 1975
45.45 + 1.067*t - t**2/260.0 - t**3/718.0
when 1986...2005
t = year - 2000
63.86 + 0.3345*t - 0.060374*t**2 + 0.0017275*t**3 + 0.000651814*t**4 + 0.00002373599*t**5
when 2005...2050
t = year - 2000
62.92 + 0.32217*t + 0.005589*t**2
when 2050...2100
-20 + 32*((year - 1820)/100.0)**2 - 0.5628*(2150 - year)
0.0

```

### `定数定義`

```ruby
RAD = Math::PI / 180.0
ARCSECOND = RAD / (60 * 60)
SECONDS_PER_DAY = 24 * 60 * 60
JULIAN_YEAR = 365 + 1.0 / 4
CENTURY_DAYS = 100 * JULIAN_YEAR
J2000 = Date.new(2000, 1, 1).jd.to_f # astronomical JD at noon
JST_DAYS = Rational(9, 24)
JD_OFFSET = Rational(1, 2) - JST_DAYS
UNIX_MIDNIGHT = (Date.new(1970, 1, 1).ajd - JD_OFFSET).to_f
FIRST_YEAR = 1900
END_YEAR = 2100
(Date.new(year, 1, 1).ajd - JST_DAYS - J2000) / CENTURY_DAYS
SOLAR_RATE = 36_000.7695
LUNAR_RATE = 481_267.8809
MEAN_LUNATION = (360 * CENTURY_DAYS / (LUNAR_RATE - SOLAR_RATE)).round(6)
MONTH_ESTIMATE = MEAN_LUNATION.round(2)
SOLAR_STEP_DAYS = (360 * CENTURY_DAYS / SOLAR_RATE).round(1)
AU_KM = 149_597_870_700 / 1000.0
LIGHT_KM_S = 299_792_458 / 1000.0
FRAME_OFFSET = 0.09033 # arcsec
PRECESSION_ADJUSTMENT = 0.29965 # arcsec/century
LUNAR_PRECESSION = 5029.0966 - PRECESSION_ADJUSTMENT
ABERRATION = 20.4898 # arcsec at 1 au

```

### `correction`

```ruby
delta_t((2000 + 100*t).clamp(FIRST_YEAR.to_f, END_YEAR.to_f.prev_float)) if PRECISE.cover?(t)

```

### `solar`

```ruby
((sun(tt) + nutation(tt)) / RAD) % 360

```

### `angles`

```ruby
[(sun(tt) / RAD) % 360, (moon(lunar_emission(tt)) / RAD) % 360]

```

### `earth`

```ruby
value = 0.0

```

### `sun`

```ruby
radius = earth(EARTH_RADIUS, t / 10.0)
earth(EARTH_LONGITUDE, t / 10.0) + Math::PI - correction

```

### `moon`

```ruby
precession = t*(LUNAR_PRECESSION + t*(1.112 + t*(0.000077 - 0.00002353*t)))
longitude = 0.0
mean = 0.0

```

### `illumination`

```ruby
radius = earth(EARTH_RADIUS, tt / 10.0) * AU_KM
sine = Math.sqrt([0.0, 1 - cosine*cosine].max)
(1 + Math.cos(phase)) / 2

```

### `nutation`

```ruby
d = (297.85036 + t*(445267.11148 + t*(-0.0019142 + t/189474))) * RAD
m = (357.52772 + t*(35999.05034 + t*(-0.0001603 - t/300000))) * RAD
n = (134.96298 + t*(477198.867398 + t*(0.0086972 + t/56250))) * RAD
f = (93.27191 + t*(483202.017538 + t*(-0.0036825 + t/327270))) * RAD
o = (125.04452 + t*(-1934.136261 + t*(0.0020708 + t/450000))) * RAD
sum * ARCSECOND * 0.0001
```

## [qreki.rb](../lib/qreki.rb) の数値 383 個（重複を含む）

### `定数定義`

```ruby
GREGORIAN_CENTURY = Astronomy::CENTURY_DAYS - 1 + 1.0 / 4
GREGORIAN_YEAR = GREGORIAN_CENTURY / 100
MARCH_SCALE = 30.59
MARCH_EPOCH = Date.new(0, 3, 1, Date::GREGORIAN).jd - 1 - MARCH_SCALE.floor - 1
INVERSE_OFFSET = (49 * GREGORIAN_CENTURY).floor - MARCH_EPOCH - MARCH_SCALE.floor

```

### `record_for`

```ruby
qreki.year    = array[0]
qreki.uruu    = array[1]
qreki.month   = array[2]
qreki.day     = array[3]

```

### `calc_kyureki`

```ruby
jd = ymdt2jd(year, mon, day, 0, 0, 0).floor
[lunar_year, leap, month, jd - start + 1]

```

### `winter_interval`

```ruby
winter = mon < 11 ? year - 1 : year
winter -= 1

```

### `solstice_months`

```ruby
solstices = [year, year + 1].map do |y|
december = ymdt2jd(y, 12, 31, 0, 0, 0)
calc_chu(december, 90, algorithm: algorithm)
calc_saku((solstice.floor + 1).to_f.prev_float, algorithm: algorithm).floor
while starts.last + 30 < limit
angle = elongation(starts.last + 30.0, algorithm)
starts << starts.last + (angle > 0 && angle < 180 ? 29 : 30)
raise RangeError, "invalid month boundary" unless (29..30).cover?(limit - starts.last)
raise RangeError, "invalid solstice interval" unless [12, 13].include?(starts.size)
if starts.size == 13
leap_index = (1...starts.size).find do |i|
finish = starts.fetch(i + 1, limit)
principal[i] = chu_with_longitude(finish.to_f.prev_float, 30, algorithm: algorithm).freeze
offset = i - (leap_index && i >= leap_index ? 1 : 0)
lunar_year = offset < 2 ? year : year + 1
[start, lunar_year, i == leap_index, (10 + offset) % 12 + 1].freeze
cache.shift if cache.size >= 16

```

### `chu_with_longitude`

```ruby
t = (tm2 + 0.5) / Astronomy::CENTURY_DAYS + (tm1 - Astronomy::J2000) / Astronomy::CENTURY_DAYS
if delta_rm > 180.0
delta_rm -= 360.0
elsif delta_rm < -180.0
delta_rm += 360.0
step = delta_rm * Astronomy::SOLAR_STEP_DAYS / 360.0
if tm2 < 0
tm1 -= 1.0
tm2 += 1.0
break if (delta_t1 + delta_t2).abs <= 1.0 / Astronomy::SECONDS_PER_DAY
t = (tm2 + 0.5) / Astronomy::CENTURY_DAYS + (tm1 - Astronomy::J2000) / Astronomy::CENTURY_DAYS

```

### `calc_saku`

```ruby
return last if last && tm >= last && tm - last < 28

```

### `preceding_conjunction`

```ruby
estimate = tm - phase * Astronomy::MEAN_LUNATION / 360
left = estimate - 5
right = [estimate + 5, tm].min
low = elongation(left, algorithm) - 360
unless low.between?(-180, 0) && high.between?(0, 180)
solve_phase(left, right, low, high, 0, algorithm)

```

### `solve_phase`

```ruby
48.times do |i|
if i < 8 && fy != fx
probe = (left + right) / 2.0 unless probe && probe > left && probe < right
value -= 360 if value > 180

```

### `normalization_angle`

```ruby
if angle >= 0.0
return         angle - 360.0 * ( angle / 360.0 ).to_i
return 360.0 + angle - 360.0 * ( angle / 360.0 ).to_i

```

### `longitude_sun`

```ruby
th  = 0.0004 * Math.cos( RAD_PER_DEGREE * normalization_angle(  31557.0  * t + 161.0  ) )
th += 0.0004 * Math.cos( RAD_PER_DEGREE * normalization_angle(  29930.0  * t +  48.0  ) )
th += 0.0005 * Math.cos( RAD_PER_DEGREE * normalization_angle(   2281.0  * t + 221.0  ) )
th += 0.0005 * Math.cos( RAD_PER_DEGREE * normalization_angle(    155.0  * t + 118.0  ) )
th += 0.0006 * Math.cos( RAD_PER_DEGREE * normalization_angle(  33718.0  * t + 316.0  ) )
th += 0.0007 * Math.cos( RAD_PER_DEGREE * normalization_angle(   9038.0  * t +  64.0  ) )
th += 0.0007 * Math.cos( RAD_PER_DEGREE * normalization_angle(   3035.0  * t + 110.0  ) )
th += 0.0007 * Math.cos( RAD_PER_DEGREE * normalization_angle(  65929.0  * t +  45.0  ) )
th += 0.0013 * Math.cos( RAD_PER_DEGREE * normalization_angle(  22519.0  * t + 352.0  ) )
th += 0.0015 * Math.cos( RAD_PER_DEGREE * normalization_angle(  45038.0  * t + 254.0  ) )
th += 0.0018 * Math.cos( RAD_PER_DEGREE * normalization_angle( 445267.0  * t + 208.0  ) )
th += 0.0018 * Math.cos( RAD_PER_DEGREE * normalization_angle(     19.0  * t + 159.0  ) )
th += 0.0020 * Math.cos( RAD_PER_DEGREE * normalization_angle(  32964.0  * t + 158.0  ) )
th += 0.0200 * Math.cos( RAD_PER_DEGREE * normalization_angle(  71998.1  * t + 265.1  ) )
th -= 0.0048 * Math.cos( RAD_PER_DEGREE * normalization_angle(  35999.05 * t + 267.52 ) ) * t
th += 1.9147 * Math.cos( RAD_PER_DEGREE * normalization_angle(  35999.05 * t + 267.52 ) )
ang = normalization_angle( ang + 280.4659 )

```

### `longitude_moon`

```ruby
th =  0.0003 * Math.cos( RAD_PER_DEGREE * normalization_angle( 2322131.0  * t + 191.0  ) )
th += 0.0003 * Math.cos( RAD_PER_DEGREE * normalization_angle(    4067.0  * t +  70.0  ) )
th += 0.0003 * Math.cos( RAD_PER_DEGREE * normalization_angle(  549197.0  * t + 220.0  ) )
th += 0.0003 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1808933.0  * t +  58.0  ) )
th += 0.0003 * Math.cos( RAD_PER_DEGREE * normalization_angle(  349472.0  * t + 337.0  ) )
th += 0.0003 * Math.cos( RAD_PER_DEGREE * normalization_angle(  381404.0  * t + 354.0  ) )
th += 0.0003 * Math.cos( RAD_PER_DEGREE * normalization_angle(  958465.0  * t + 340.0  ) )
th += 0.0004 * Math.cos( RAD_PER_DEGREE * normalization_angle(   12006.0  * t + 187.0  ) )
th += 0.0004 * Math.cos( RAD_PER_DEGREE * normalization_angle(   39871.0  * t + 223.0  ) )
th += 0.0005 * Math.cos( RAD_PER_DEGREE * normalization_angle(  509131.0  * t + 242.0  ) )
th += 0.0005 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1745069.0  * t +  24.0  ) )
th += 0.0005 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1908795.0  * t +  90.0  ) )
th += 0.0006 * Math.cos( RAD_PER_DEGREE * normalization_angle( 2258267.0  * t + 156.0  ) )
th += 0.0006 * Math.cos( RAD_PER_DEGREE * normalization_angle(  111869.0  * t +  38.0  ) )
th += 0.0007 * Math.cos( RAD_PER_DEGREE * normalization_angle(   27864.0  * t + 127.0  ) )
th += 0.0007 * Math.cos( RAD_PER_DEGREE * normalization_angle(  485333.0  * t + 186.0  ) )
th += 0.0007 * Math.cos( RAD_PER_DEGREE * normalization_angle(  405201.0  * t +  50.0  ) )
th += 0.0007 * Math.cos( RAD_PER_DEGREE * normalization_angle(  790672.0  * t + 114.0  ) )
th += 0.0008 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1403732.0  * t +  98.0  ) )
th += 0.0009 * Math.cos( RAD_PER_DEGREE * normalization_angle(  858602.0  * t + 129.0  ) )
th += 0.0011 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1920802.0  * t + 186.0  ) )
th += 0.0012 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1267871.0  * t + 249.0  ) )
th += 0.0016 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1856938.0  * t + 152.0  ) )
th += 0.0018 * Math.cos( RAD_PER_DEGREE * normalization_angle(  401329.0  * t + 274.0  ) )
th += 0.0021 * Math.cos( RAD_PER_DEGREE * normalization_angle(  341337.0  * t +  16.0  ) )
th += 0.0021 * Math.cos( RAD_PER_DEGREE * normalization_angle(   71998.0  * t +  85.0  ) )
th += 0.0021 * Math.cos( RAD_PER_DEGREE * normalization_angle(  990397.0  * t + 357.0  ) )
th += 0.0022 * Math.cos( RAD_PER_DEGREE * normalization_angle(  818536.0  * t + 151.0  ) )
th += 0.0023 * Math.cos( RAD_PER_DEGREE * normalization_angle(  922466.0  * t + 163.0  ) )
th += 0.0024 * Math.cos( RAD_PER_DEGREE * normalization_angle(   99863.0  * t + 122.0  ) )
th += 0.0026 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1379739.0  * t +  17.0  ) )
th += 0.0027 * Math.cos( RAD_PER_DEGREE * normalization_angle(  918399.0  * t + 182.0  ) )
th += 0.0028 * Math.cos( RAD_PER_DEGREE * normalization_angle(    1934.0  * t + 145.0  ) )
th += 0.0037 * Math.cos( RAD_PER_DEGREE * normalization_angle(  541062.0  * t + 259.0  ) )
th += 0.0038 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1781068.0  * t +  21.0  ) )
th += 0.0040 * Math.cos( RAD_PER_DEGREE * normalization_angle(     133.0  * t +  29.0  ) )
th += 0.0040 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1844932.0  * t +  56.0  ) )
th += 0.0040 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1331734.0  * t + 283.0  ) )
th += 0.0050 * Math.cos( RAD_PER_DEGREE * normalization_angle(  481266.0  * t + 205.0  ) )
th += 0.0052 * Math.cos( RAD_PER_DEGREE * normalization_angle(   31932.0  * t + 107.0  ) )
th += 0.0068 * Math.cos( RAD_PER_DEGREE * normalization_angle(  926533.0  * t + 323.0  ) )
th += 0.0079 * Math.cos( RAD_PER_DEGREE * normalization_angle(  449334.0  * t + 188.0  ) )
th += 0.0085 * Math.cos( RAD_PER_DEGREE * normalization_angle(  826671.0  * t + 111.0  ) )
th += 0.0100 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1431597.0  * t + 315.0  ) )
th += 0.0107 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1303870.0  * t + 246.0  ) )
th += 0.0110 * Math.cos( RAD_PER_DEGREE * normalization_angle(  489205.0  * t + 142.0  ) )
th += 0.0125 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1443603.0  * t +  52.0  ) )
th += 0.0154 * Math.cos( RAD_PER_DEGREE * normalization_angle(   75870.0  * t +  41.0  ) )
th += 0.0304 * Math.cos( RAD_PER_DEGREE * normalization_angle(  513197.9  * t + 222.5  ) )
th += 0.0347 * Math.cos( RAD_PER_DEGREE * normalization_angle(  445267.1  * t +  27.9  ) )
th += 0.0409 * Math.cos( RAD_PER_DEGREE * normalization_angle(  441199.8  * t +  47.4  ) )
th += 0.0458 * Math.cos( RAD_PER_DEGREE * normalization_angle(  854535.2  * t + 148.2  ) )
th += 0.0533 * Math.cos( RAD_PER_DEGREE * normalization_angle( 1367733.1  * t + 280.7  ) )
th += 0.0571 * Math.cos( RAD_PER_DEGREE * normalization_angle(  377336.3  * t +  13.2  ) )
th += 0.0588 * Math.cos( RAD_PER_DEGREE * normalization_angle(   63863.5  * t + 124.2  ) )
th += 0.1144 * Math.cos( RAD_PER_DEGREE * normalization_angle(  966404.0  * t + 276.5  ) )
th += 0.1851 * Math.cos( RAD_PER_DEGREE * normalization_angle(   35999.05 * t +  87.53 ) )
th += 0.2136 * Math.cos( RAD_PER_DEGREE * normalization_angle(  954397.74 * t + 179.93 ) )
th += 0.6583 * Math.cos( RAD_PER_DEGREE * normalization_angle(  890534.22 * t + 145.7  ) )
th += 1.2740 * Math.cos( RAD_PER_DEGREE * normalization_angle(  413335.35 * t +  10.74 ) )
th += 6.2888 * Math.cos( RAD_PER_DEGREE * normalization_angle( 477198.868 * t +  44.963) )
ang = normalization_angle( ang + 218.3162 )

```

### `ymdt2jd`

```ruby
if mon < 3
year -= 1
mon  += 12
jd += ( year / 400.0 ).to_i
jd -= ( year / 100.0 ).to_i
jd += ( MARCH_SCALE * ( mon - 2 ) ).to_i
t  = sec / 3600.0
t += min / 60.0
t  = t / 24.0

```

### `jd2ymdt`

```ruby
x2 = x0 - ( GREGORIAN_CENTURY * x1 + 0.75 ).to_i
x3 = ( ( x2+1 ) / GREGORIAN_YEAR ).to_i
x4 = x2 - ( Astronomy::JULIAN_YEAR * x3 ).to_i + 31.0
x6 = ( x5.to_i / 11.0 ).to_i
time[2] = x4 - ( MARCH_SCALE * x5 ).to_i
time[1] = x5 - 12 * x6 + 2
time[0] = 100 * ( x1 - 49 ) + x3 + x6
if time[1] == 2 && time[2] > 28
if time[0] % 100 == 0 && time[0] % 400 == 0
time[2] = 29
elsif time[0] % 4 ==0
time[2]=29
time[2]=28
time[3] = (  tm / 3600.0 ).to_i
time[4] = ( (tm - 3600.0 * time[3] ) / 60.0 ).to_i
time[5] = (  tm - 3600.0 * time[3] - 60 * time[4] ).to_i

```

### `rokuyou_for`

```ruby
ROKUYOU[(month + day) % 6].dup

```

### `sekki`

```ruby
today = solar_angle(date, algorithm).div(15)
tomorrow = solar_angle(date + 1, algorithm).div(15)

```

### `shunbun`

```ruby
day = (20.8431 + 0.242194 * ( year - 1980 ) - ( year - 1980 ) / 4).to_i
sreki.month = 3

```

### `shuubun`

```ruby
day = (23.2488 + 0.242194 * ( year - 1980 ) - ( year - 1980 ) / 4).to_i
sreki.month = 9
```

## [qreki/calendar.rb](../lib/qreki/calendar.rb) の数値 153 個（重複を含む）

### `定数定義`

```ruby
SOLAR_EVENTS = { 27 => "春土用入り", 80 => "入梅", 100 => "半夏生",
117 => "夏土用入り", 207 => "秋土用入り", 297 => "冬土用入り" }.freeze

```

### `month_name`

```ruby
MONTHS.fetch(month - 1)

```

### `to_date`

```ruby
unless year.is_a?(Integer) && month.is_a?(Integer) && month.between?(1, 12) &&
day.is_a?(Integer) && day.between?(1, 30) && [true, false].include?(uruu)
first + (day - 1)

```

### `calendar`

```ruby
if parts && parts[3] < 29
parts[3] += 1

```

### `kou`

```ruby
SEASONS[((solar_angle(date + 1) - 315) % 360).div(5)]

```

### `zassetsu`

```ruby
events = { spring - 1 => "節分", spring + 87 => "八十八夜",
spring + 209 => "二百十日", spring + 219 => "二百二十日" }
events[equinox - 3] = "#{season}彼岸入り"
events[equinox + 3] = "#{season}彼岸明け"
span = (solar_angle(date + 1) - start) % 360
events[date] = name if (angle - start) % 360 < span

```

### `eto`

```ruby
index = ((solar_angle(date + 1) - 315) % 360).div(30)
year -= 1 if date.month <= 2 && index >= 10
{ year: cycle(year - 4), month: cycle((year - 4) * 12 + 2 + index),
day: cycle(date.jd - Date.new(2000, 1, 7).jd) }

```

### `moon_phases`

```ruby
sector = elongation(midnight(day)).div(180)
finish = [day + 10, range.end].min
following = elongation(midnight(finish)).div(180)
while right - left > 1
mid = left + (right - left).to_i.div(2)
elongation(midnight(mid)).div(180) == sector ? left = mid : right = mid

```

### `moon_phase_times`

```ruby
cache.shift if cache.size >= 16

```

### `next_new_moon`

```ruby
next_phase(after, 0)

```

### `next_full_moon`

```ruby
next_phase(after, 2)

```

### `lunation_length`

```ruby
calc_saku(first + 32) - first

```

### `solar_term_times`

```ruby
start = midnight(Date.new(year, 1, 1))
finish = midnight(Date.new(year + 1, 1, 1))
instant, angle = chu_with_longitude(probe, 15, algorithm: algorithm)
events[jst_time(instant)] = TERMS.fetch(angle.to_i / 15).dup
probe = instant - 10
cache.shift if cache.size >= 8

```

### `compare_algorithms`

```ruby
other_year = time.month == 1 ? year - 1 : year + 1

```

### `near_midnight`

```ruby
def near_midnight(year, minutes: 5, algorithm: :precise)
raise ArgumentError, "minutes must be in 0..720" unless (0..720).cover?(minutes)
offset = time.hour * 3600 + time.min * 60 + time.sec + time.subsec.to_f
offset -= Astronomy::SECONDS_PER_DAY if offset >= Astronomy::SECONDS_PER_DAY / 2
{ name: name, time: time, seconds: offset } if offset.abs <= minutes * 60

```

### `explain`

```ruby
day = jd - interval[:months][index].first + 1
saku: month_saku(current[:first_date]), next_saku: month_saku(current[:last_date] + 1)

```

### `month_saku`

```ruby
cache.shift if cache.size >= 32
cache[date] = jst_time(calc_saku(midnight(date) + 2)).freeze

```

### `month_terms`

```ruby
chu_with_longitude(finish.to_f.prev_float, 30, algorithm: :precise)
terms[jst_time(instant).freeze] = TERMS.fetch(angle.to_i / 15).freeze
break if instant - start < 28
instant, angle = chu_with_longitude(instant - 1, 30, algorithm: :precise)

```

### `explanation_months`

```ruby
cache.shift if cache.size >= 4
finish = starts[i + 1]
{ year: y, month: m, leap: leap, first_date: Date.jd(start + 1).freeze,

```

### `preceding_saku`

```ruby
first == jd && jst_time(first) > date.to_time ? calc_saku(jd - 1) : first

```

### `observation_jd`

```ruby
def observation_jd(date, hour = 12)
when Date then midnight(date) + hour / 24.0

```

### `next_phase`

```ruby
start = observation_jd(after, 0)
each_quarter(start.prev_float.floor.to_f, start + 31, :precise, index) do |jd, _|

```

### `each_quarter`

```ruby
right = [left + 5, limit.prev_float].min
index = following.div(90)
if angle.div(90) != index && (wanted.nil? || index == wanted)
solve_phase(left, right, angle - 90*index, following - 90*index, 90*index, algorithm)

```

### `month_bounds`

```ruby
target = [year, month, leap ? 1 : 0]
date = Date.new(year, 2, 15) + ((month - 1) * Astronomy::MONTH_ESTIMATE).round
5.times do
first = date - (day - 1)
direction = [y, m, l ? 1 : 0] <=> target
when 0
length = calc_from_date(first + 29).day == 1 ? 29 : 30
cache.shift if cache.size >= 64
when -1
date = first + 30
when 1
date = first - 1

```

### `dates`

```ruby
raise ArgumentError, "invalid month" unless month.nil? || (month.is_a?(Integer) && month.between?(1, 12))
first = Date.new(year, month || 1, 1)
first...(first >> (month ? 1 : 12))

```

### `cycle`

```ruby
STEMS[n % 10] + BRANCHES[n % 12]

```

### `midnight`

```ruby
ymdt2jd(date.year, date.month, date.day, 0, 0, 0)

```

### `centuries`

```ruby
(tm - Astronomy::J2000 + 0.5 + JST_TO_UTC) / Astronomy::CENTURY_DAYS

```

### `terms_between`

```ruby
step = start.year <= 1582 ? 1 : 14
sector = next_angle.div(15)
if angle.div(15) != sector

```

### `term_date`

```ruby
return low if high - low == 1
sector = angle.div(15)
fraction = (15 - angle % 15) / ((next_angle - angle) % 360)
guess = low + ((high - low).to_i * fraction).floor.clamp(0, (high - low).to_i - 1)
if solar_angle(guess).div(15) == sector
return guess if solar_angle(guess + 1).div(15) != sector
low = guess + 1
return guess - 1 if solar_angle(guess - 1).div(15) == sector
high = guess - 1
while high - low > 1
mid = low + (high - low).to_i.div(2)
solar_angle(mid).div(15) == sector ? low = mid : high = mid

```

### `solar_angle`

```ruby
cache.shift if cache.size >= 800
cache[key] = Astronomy.solar(centuries(day), algorithm) % 360

```

### `elongation`

```ruby
cache.shift if cache.size >= 256
cache[key] = (moon - sun) % 360
```

## [qreki/lunar.rb](../lib/qreki/lunar.rb) の数値 48 個（重複を含む）

### `initialize`

```ruby
@first_date = Qreki.to_date(year, 1, 1)
@last_date = Qreki.to_date(year + 1, 1, 1) - 1
cursor = month.last_date + 1

```

### `days`

```ruby
def days = (last_date - first_date).to_i + 1

```

### `each`

```ruby
1.upto(days) { |day| yield LunarDate.new(year, month, day, uruu: leap?) }

```

### `initialize`

```ruby
@first_date = Qreki.to_date(year, month, 1, uruu: uruu)
@days = Qreki.calc_from_date(first_date + 29).day == 1 ? 29 : 30
@last_date = first_date + days - 1

```

### `large?`

```ruby
def large? = days == 30

```

### `small?`

```ruby
def small? = days == 29

```

### `month_name`

```ruby
def month_name = MONTHS.fetch(month - 1)

```

### `next_saku`

```ruby
def next_saku = conjunction(last_date + 1)

```

### `midnight`

```ruby
Qreki.ymdt2jd(date.year, date.month, date.day, 0, 0, 0)

```

### `conjunction`

```ruby
seconds = (Qreki.calc_saku(start + 2) - start) * Astronomy::SECONDS_PER_DAY
Time.new(date.year, date.month, date.day, 0, 0, 0, "+09:00") + seconds.round

```

### `parse`

```ruby
new(match[1].to_i, match[3].to_i, match[4].to_i, uruu: match[2] == "閏")

```

### `month_name`

```ruby
def month_name = MONTHS.fetch(month - 1)

```

### `next_day`

```ruby
def next_day(n = 1) = self + count(n)

```

### `prev_day`

```ruby
def prev_day(n = 1) = self - count(n)

```

### `beginning_of_month`

```ruby
def beginning_of_month = self - (day - 1)

```

### `beginning_of_year`

```ruby
def beginning_of_year = self.class.new(year, 1, 1)

```

### `end_of_year`

```ruby
def end_of_year = self.class.new(year + 1, 1, 1) - 1

```

### `yday`

```ruby
def yday = self - beginning_of_year + 1

```

### `days_in_year`

```ruby
def days_in_year = end_of_year - beginning_of_year + 1

```

### `next_month`

```ruby
def next_month(n = 1)
boundary = n.positive? ? target.last_date + 1 : target.first_date - 1

```

### `prev_month`

```ruby
def prev_month(n = 1) = next_month(-count(n))

```

### `next_year`

```ruby
def next_year(n = 1) = anniversary(year + count(n))

```

### `prev_year`

```ruby
def prev_year(n = 1) = next_year(-count(n))
```

## [qreki/recurrence.rb](../lib/qreki/recurrence.rb) の数値 8 個（重複を含む）

### `next_occurrence`

```ruby
uruu: false, leap_month: :skip, missing_day: :skip, within: 100)

```

### `monthly`

```ruby
validate_recurrence(1, day, false, :skip, missing_day)

```

### `validate_recurrence`

```ruby
raise ArgumentError, "invalid month" unless month.is_a?(Integer) && month.between?(1, 12)
raise ArgumentError, "invalid day" unless day.is_a?(Integer) && day.between?(1, 30)

```

### `occurrence`

```ruby
if leap && !valid_date?(year, month, 1, uruu: true)

```

### `day_in_month`

```ruby
month.first_date + ([day, month.days].min - 1)
```
