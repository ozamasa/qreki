# frozen_string_literal: true

module Qreki
  TERMS = %w[春分 清明 穀雨 立夏 小満 芒種 夏至 小暑 大暑 立秋 処暑 白露
             秋分 寒露 霜降 立冬 小雪 大雪 冬至 小寒 大寒 立春 雨水 啓蟄].freeze
  SEASONS = %w[
    東風解凍 黄鶯睍睆 魚上氷 土脉潤起 霞始靆 草木萌動 蟄虫啓戸 桃始笑 菜虫化蝶
    雀始巣 桜始開 雷乃発声 玄鳥至 鴻雁北 虹始見 葭始生 霜止出苗 牡丹華
    蛙始鳴 蚯蚓出 竹笋生 蚕起食桑 紅花栄 麦秋至 螳螂生 腐草為蛍 梅子黄
    乃東枯 菖蒲華 半夏生 温風至 蓮始開 鷹乃学習 桐始結花 土潤溽暑 大雨時行
    涼風至 寒蝉鳴 蒙霧升 綿柎開 天地始粛 禾乃登 草露白 鶺鴒鳴 玄鳥去
    雷乃収声 蟄虫坏戸 水始涸 鴻雁来 菊花開 蟋蟀在戸 霜始降 霎時施 楓蔦黄
    山茶始開 地始凍 金盞香 虹蔵不見 朔風払葉 橘始黄 閉塞成冬 熊蟄穴 鱖魚群
    乃東生 麋角解 雪下出麦 芹乃栄 水泉動 雉始雊 款冬華 水沢腹堅 雞始乳
  ].freeze
  MONTHS = %w[睦月 如月 弥生 卯月 皐月 水無月 文月 葉月 長月 神無月 霜月 師走].freeze
  STEMS = "甲乙丙丁戊己庚辛壬癸"
  BRANCHES = "子丑寅卯辰巳午未申酉戌亥"
  SOLAR_EVENTS = { 27 => "春土用入り", 80 => "入梅", 100 => "半夏生",
                   117 => "夏土用入り", 207 => "秋土用入り", 297 => "冬土用入り" }.freeze

  class Qrk
    # 睦月、如月などの和風月名を返します。
    # @return [String] 睦月、如月などの和風月名を返します。
    # @example
    #   Qreki.calc(2033, 12, 22).month_name
    def month_name
      MONTHS.fetch(month - 1)
    end
  end

  class << self
    # 閏月を区別して旧暦から新暦に変換します。
    # @param year [Integer] 旧暦年
    # @param month [Integer] 月（1〜12）
    # @param day [Integer] 日
    # @param uruu [Boolean] 閏月なら true。通常月は false。
    # @return [Date] 閏月を区別して旧暦から新暦に変換します。
    # @raise [ArgumentError] 対象の旧暦日付が存在しない場合。
    # @example
    #   Qreki.to_date(2033, 11, 1, uruu: true)
    def to_date(year, month, day, uruu: false)
      unless year.is_a?(Integer) && month.is_a?(Integer) && month.between?(1, 12) &&
             day.is_a?(Integer) && day.between?(1, 30) && [true, false].include?(uruu)
        raise ArgumentError, "invalid lunar date"
      end

      first, length = month_bounds(year, month, uruu)
      raise ArgumentError, "nonexistent lunar date" if day > length

      first + (day - 1)
    end

    # 新暦の年月または一年間の各日と旧暦情報を対応付けます。
    # @param year [Integer] 新暦年
    # @param month [Integer,nil] 新暦月。省略すると一年分。
    # @return [Hash{Date => Qreki::Qrk}] 新暦の年月または一年間の各日と旧暦情報を対応付けます。
    # @raise [ArgumentError] 月が範囲外の場合。
    # @example
    #   Qreki.calendar(2026, 2).fetch(Date.new(2026, 2, 17)).day
    def calendar(year, month = nil)
      parts = nil
      range = dates(year, month)
      terms = terms_between(range)
      range.to_h do |date|
        # Day 30 may already belong to the following month.
        if parts && parts[3] < 29
          parts[3] += 1
        else
          parts = calc_kyureki(date.year, date.month, date.day)
        end
        [date, record_for(date, parts, term: terms.fetch(date) { +"" })]
      end
    end

    # 新暦年の二十四節気を日付順に返します。
    # @param year [Integer] 新暦年
    # @return [Hash{Date => String}] 新暦年の二十四節気を日付順に返します。
    # @example
    #   Qreki.sekki_list(2026).key("立春")
    def sekki_list(year)
      terms_between(dates(year))
    end

    # 指定日にあたる七十二候の名前を返します。
    # @param date [Date] 新暦の日付
    # @return [String] 指定日にあたる七十二候の名前を返します。
    # @example
    #   Qreki.kou(Date.new(2026, 2, 4))
    def kou(date)
      SEASONS[((solar_angle(date + 1) - 315) % 360).div(5)]
    end

    # 節分、彼岸入り、土用入りなどの雑節を新暦の日付順に返します。
    # @param year [Integer] 新暦年
    # @return [Hash{Date => String}] 節分、彼岸入り、土用入りなどの雑節を新暦の日付順に返します。
    # @example
    #   Qreki.zassetsu(2026).key("節分")
    def zassetsu(year)
      terms = sekki_list(year).invert
      spring = terms.fetch("立春")
      events = { spring - 1 => "節分", spring + 87 => "八十八夜",
                 spring + 209 => "二百十日", spring + 219 => "二百二十日" }
      %w[春 秋].each do |season|
        equinox = terms.fetch("#{season}分")
        events[equinox - 3] = "#{season}彼岸入り"
        events[equinox + 3] = "#{season}彼岸明け"
      end
      dates(year).each do |date|
        start = solar_angle(date)
        span = (solar_angle(date + 1) - start) % 360
        SOLAR_EVENTS.each do |angle, name|
          events[date] = name if (angle - start) % 360 < span
        end
      end
      events.sort.to_h
    end

    # 年・月・日の干支を :year、:month、:day で返します。年は立春、月は節入りで変わります。
    # @param date [Date] 新暦の日付
    # @return [Hash{Symbol => String}] 年・月・日の干支を :year、:month、:day で返します。年は立春、月は節入りで変わります。
    # @example
    #   Qreki.eto(Date.new(2026, 2, 4))
    def eto(date)
      # Solar year starts at 315 degrees, months at each subsequent 30 degrees.
      index = ((solar_angle(date + 1) - 315) % 360).div(30)
      year = date.year
      year -= 1 if date.month <= 2 && index >= 10
      { year: cycle(year - 4), month: cycle((year - 4) * 12 + 2 + index),
        day: cycle(date.jd - Date.new(2000, 1, 7).jd) }
    end

    # Elapsed days since conjunction at noon JST.

    # 日本時間の正午の月齢を、直前の朔からの経過日数で返します。夕方以降に新月になる日は約29の場合があります。
    # @param date [Date] 新暦の日付
    # @return [Float] 日本時間の正午の月齢を、直前の朔からの経過日数で返します。夕方以降に新月になる日は約29の場合があります。
    # @example
    #   Qreki.moon_age(Date.new(2017, 2, 27)).round(3)
    def moon_age(date)
      noon = midnight(date) + 0.5
      noon - calc_saku(noon)
    end

    # 新暦の年または月に含まれる新月と満月の日を返します。
    # @param year [Integer] 新暦年
    # @param month [Integer,nil] 新暦月。省略すると一年分。
    # @return [Hash{Date => String}] 新暦の年または月に含まれる新月と満月の日を返します。
    # @raise [ArgumentError] 月が範囲外の場合。
    # @example
    #   Qreki.moon_phases(2017, 2)
    def moon_phases(year, month = nil)
      dates(year, month).each_with_object({}) do |date, result|
        start = midnight(date)
        before = elongation(start).div(180)
        after = elongation(start + 1).div(180)
        next if before == after

        if after.zero?
          # A corrected conjunction can fall on the preceding civil day.
          offset = calc_saku(start + 2).floor - start.floor
          result[date + offset] = "新月"
        else
          result[date] = "満月"
        end
      end
    end

    private

    # Keep only immutable boundaries. Never share the mutable public Qrk records.
    def month_bounds(year, month, leap)
      cache = Thread.current[:qreki_month_bounds] ||= {}
      key = [year, month, leap]
      return cache[key] if cache.key?(key)

      # Estimate the middle of the target month, then step across actual
      # month boundaries. The extra month may fall anywhere in the year.
      target = [year, month, leap ? 1 : 0]
      date = Date.new(year, 2, 15) + ((month - 1) * 29.53).round
      previous_direction = nil
      5.times do
        y, l, m, day = calc_kyureki(date.year, date.month, date.day)
        first = date - (day - 1)
        direction = [y, m, l ? 1 : 0] <=> target
        # Crossing the target without finding it means the leap month is absent.
        break if previous_direction && direction == -previous_direction

        previous_direction = direction
        case direction
        when 0
          length = calc_from_date(first + 29).day == 1 ? 29 : 30
          cache.shift if cache.size >= 64
          return cache[key] = [first.freeze, length].freeze
        when -1
          date = first + 30
        when 1
          date = first - 1
        end
      end
      raise ArgumentError, "nonexistent lunar date"
    end

    def dates(year, month = nil)
      raise ArgumentError, "invalid month" unless month.nil? || (1..12).include?(month)

      first = Date.new(year, month || 1, 1)
      first...(first >> (month ? 1 : 12))
    end

    def cycle(n)
      STEMS[n % 10] + BRANCHES[n % 12]
    end

    def midnight(date)
      ymdt2jd(date.year, date.month, date.day, 0, 0, 0)
    end

    def centuries(tm)
      (tm - 2451545.0 + 0.5 + JST_TO_UTC) / 36525.0
    end

    # Solar longitude advances less than one 15-degree sector in 14 days.
    # Keep daily checks across Ruby Date's Julian/Gregorian reform.
    def terms_between(range)
      entries = {}
      start = range.begin
      step = start.year <= 1582 ? 1 : 14
      angle = solar_angle(start)
      while start < range.end
        finish = [start + step, range.end].min
        next_angle = solar_angle(finish)
        sector = next_angle.div(15)
        if angle.div(15) != sector
          date = term_date(start, finish, angle, next_angle)
          entries[date] = TERMS[sector].dup
        end
        start, angle = finish, next_angle
      end
      entries
    end

    # Interpolation only chooses a candidate. Verify both midnights with
    # the full series and bisect the remaining interval if necessary.
    def term_date(low, high, angle, next_angle)
      return low if high - low == 1

      sector = angle.div(15)
      fraction = (15 - angle % 15) / ((next_angle - angle) % 360)
      guess = low + ((high - low).to_i * fraction).floor.clamp(0, (high - low).to_i - 1)
      if solar_angle(guess).div(15) == sector
        return guess if solar_angle(guess + 1).div(15) != sector

        low = guess + 1
      else
        return guess - 1 if solar_angle(guess - 1).div(15) == sector

        high = guess - 1
      end
      while high - low > 1
        mid = low + (high - low).to_i.div(2)
        solar_angle(mid).div(15) == sector ? low = mid : high = mid
      end
      low
    end

    def solar_angle(date, algorithm = :precise)
      day = midnight(date)
      cache = Thread.current[:qreki_solar_angles] ||= {}
      key = [day, algorithm]
      return cache[key] if cache.key?(key)

      cache.shift if cache.size >= 800
      cache[key] = Astronomy.solar(centuries(day), algorithm) % 360
    end

    def elongation(tm, algorithm = :precise)
      t = centuries(tm)
      sun, moon = Astronomy.angles(t, algorithm)
      (moon - sun) % 360
    end
  end
end
