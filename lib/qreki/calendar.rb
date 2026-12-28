# frozen_string_literal: true

module Qreki
  # 旧暦の計算根拠。Hash のキーと読み取り用メソッドの両方で参照できます。
  class Explanation < Hash
    # 判定した旧暦日を返します。
    # @return [LunarDate] 判定した旧暦日
    # @example
    #   Qreki.explain(Date.new(2033, 12, 22)).lunar_date
    def lunar_date
      fetch(:lunar_date)
    end

    # 旧暦月が始まる日の朔を返します。
    # @return [Time] 旧暦月が始まる日の朔
    # @example
    #   Qreki.explain(Date.new(2033, 12, 22)).new_moon
    def new_moon
      fetch(:saku)
    end

    # 翌月が始まる日の朔を返します。
    # @return [Time] 翌月が始まる日の朔
    # @example
    #   Qreki.explain(Date.new(2033, 12, 22)).next_new_moon
    def next_new_moon
      fetch(:next_saku)
    end

    # 判定に使った二つの冬至を返します。
    # @return [Array] 判定に使った二つの冬至
    # @example
    #   Qreki.explain(Date.new(2033, 12, 22)).winter_solstices
    def winter_solstices
      fetch(:solstices)
    end

    # 対象月に入る中気の時刻と名称を返します。
    # @return [Hash] 対象月に入る中気の時刻と名称
    # @example
    #   Qreki.explain(Date.new(2033, 12, 22)).principal_terms
    def principal_terms
      fetch(:month).fetch(:chuki)
    end

    # 冬至から次の冬至までの閏月、なければnilを返します。
    # @return [Hash,nil] 冬至から次の冬至までの閏月、なければnil
    # @example
    #   Qreki.explain(Date.new(2033, 12, 22)).leap_month
    def leap_month
      fetch(:leap_month)
    end

    # 冬至月から次の冬至月の直前までの全月を返します。
    # @return [Array] 冬至月から次の冬至月の直前までの全月
    # @example
    #   Qreki.explain(Date.new(2033, 12, 22)).months
    def months
      fetch(:months)
    end

    # 閏月判定の理由を返します。
    # @return [Symbol] 閏月判定の理由
    # @example
    #   Qreki.explain(Date.new(2033, 12, 22)).reason
    def reason
      fetch(:reason)
    end
  end

  PHASE_NAMES = %w[新月 上弦 満月 下弦].map(&:freeze).freeze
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
    # @param date [Date,Time,DateTime] 新暦の日付。時刻は日本時間の日付に変換。
    # @return [String] 指定日にあたる七十二候の名前を返します。
    # @example
    #   Qreki.kou(Date.new(2026, 2, 4))
    def kou(date)
      date = jst_date(date)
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
    # @param date [Date,Time,DateTime] 新暦の日付。時刻は日本時間の日付に変換。
    # @return [Hash{Symbol => String}] 年・月・日の干支を :year、:month、:day で返します。年は立春、月は節入りで変わります。
    # @example
    #   Qreki.eto(Date.new(2026, 2, 4))
    def eto(date)
      date = jst_date(date)
      # Solar year starts at 315 degrees, months at each subsequent 30 degrees.
      index = ((solar_angle(date + 1) - 315) % 360).div(30)
      year = date.year
      year -= 1 if date.month <= 2 && index >= 10
      { year: cycle(year - 4), month: cycle((year - 4) * 12 + 2 + index),
        day: cycle(date.jd - Date.new(2000, 1, 7).jd) }
    end

    # 直前の朔からの経過日数です。日付だけなら日本時間の正午を使います。
    # @param date [Date,Time,DateTime] 新暦日または時刻
    # @return [Float] 月齢（日）
    # @example
    #   Qreki.moon_age(Time.new(2017, 2, 27, 0, 0, 0, "+09:00"))
    def moon_age(date)
      jd = observation_jd(date)
      jd - preceding_saku(date, jd)
    end

    # 新暦の年または月に含まれる新月と満月の日を返します。
    # @param year [Integer] 新暦年
    # @param month [Integer,nil] 新暦月。省略すると一年分。
    # @return [Hash{Date => String}] 日本時間の日付と新月・満月の名前
    # @example
    #   Qreki.moon_phases(2017, 2)
    def moon_phases(year, month = nil)
      range = dates(year, month)
      result = {}
      # In ten days the moon gains less than 180 degrees on the sun.
      # Locate the civil day by bisection, without solving for a time.
      day = range.begin
      sector = elongation(midnight(day)).div(180)
      while day < range.end
        finish = [day + 10, range.end].min
        following = elongation(midnight(finish)).div(180)
        if following != sector
          left, right = day, finish
          while right - left > 1
            mid = left + (right - left).to_i.div(2)
            elongation(midnight(mid)).div(180) == sector ? left = mid : right = mid
          end
          result[left] = following.zero? ? "新月" : "満月"
        end
        day, sector = finish, following
      end
      result
    end

    # 朔・上弦・望・下弦の瞬間を日本時間で返します。
    # @param year [Integer] 新暦年
    # @param month [Integer,nil] 新暦月。省略すると一年分。
    # @param algorithm [Symbol] :precise または :original
    # @raise [ArgumentError] 未対応の計算方式を指定した場合。
    # @return [Hash{Time => String}] 時刻順の新月・上弦・満月・下弦
    # @example
    #   Qreki.moon_phase_times(2026, 2)
    def moon_phase_times(year, month = nil, algorithm: :precise)
      check_algorithm(algorithm)
      range = dates(year, month)
      cache = Thread.current[:qreki_phases] ||= {}
      yearly = cache[[year, nil, algorithm]]
      if month && yearly
        return copy_events(yearly.select { |t, _| t.month == month })
      end
      key = [year, month, algorithm]
      return copy_events(cache[key]) if cache.key?(key)

      events = {}
      each_quarter(midnight(range.begin), midnight(range.end), algorithm) do |jd, index|
        events[jst_time(jd).freeze] = PHASE_NAMES[index]
      end
      cache.shift if cache.size >= 16
      cache[key] = events.freeze
      copy_events(events)
    end

    # 指定時刻より後の最初の新月を求めます。
    # @param after [Date,Time,DateTime] 起点。日付は日本時間の午前0時。
    # @return [Time] 次の新月の日本時間
    # @example
    #   Qreki.next_new_moon(Date.new(2026, 2, 1))
    def next_new_moon(after)
      next_phase(after, 0)
    end

    # 指定時刻より後の最初の満月を求めます。
    # @param after [Date,Time,DateTime] 起点。日付は日本時間の午前0時。
    # @return [Time] 次の満月の日本時間
    # @example
    #   Qreki.next_full_moon(Date.new(2026, 2, 1))
    def next_full_moon(after)
      next_phase(after, 2)
    end

    # 指定時刻を含む朔望月の実際の長さを推算します。
    # @param date [Date,Time,DateTime] 観測時刻。日付は日本時間の正午。
    # @return [Float] 直前の朔から次の朔までの日数
    # @example
    #   Qreki.lunation_length(Date.new(2026, 2, 18))
    def lunation_length(date)
      first = preceding_saku(date, observation_jd(date))
      calc_saku(first + 32) - first
    end

    # 地球の中心から見た月の輝面比を近似します。月食による暗さは含みません。
    # @param date [Date,Time,DateTime] 観測時刻。日付は日本時間の正午。
    # @return [Float] 照らされた面積の割合（0〜1）
    # @example
    #   Qreki.moon_illumination(Time.new(2026, 2, 17, 21, 0, 0, "+09:00"))
    def moon_illumination(date)
      jd = observation_jd(date)
      Astronomy.illumination(centuries(jd), elongation(jd))
    end

    # 日本時間の二十四節気の瞬間を新暦年ごとに返します。
    # @param year [Integer] 新暦年
    # @param algorithm [Symbol] :precise または :original
    # @raise [ArgumentError] 未対応の計算方式を指定した場合。
    # @return [Hash{Time => String}] 時刻順の節気名
    # @example
    #   Qreki.solar_term_times(2026).key("冬至")
    def solar_term_times(year, algorithm: :precise)
      check_algorithm(algorithm)
      cache = Thread.current[:qreki_terms] ||= {}
      key = [year, algorithm]
      return copy_events(cache[key]) if cache.key?(key)

      events = {}
      start = midnight(Date.new(year, 1, 1))
      finish = midnight(Date.new(year + 1, 1, 1))
      # Sample more frequently than the shortest interval between terms.
      probe = finish.prev_float
      while probe >= start
        instant, angle = chu_with_longitude(probe, 15, algorithm: algorithm)
        break if instant < start

        events[jst_time(instant)] = TERMS.fetch(angle.to_i / 15).dup
        probe = instant - 10
      end
      cache.shift if cache.size >= 8
      cache[key] = events.sort.to_h.freeze
      copy_events(cache[key])
    end

    # 計算に使う地球時と世界時の差を秒で返します。将来は予測値です。
    # @param date [Date,Time,DateTime] 観測時刻。日付は日本時間の正午。
    # @return [Float,nil] ΔTの秒数。補正対象外はnil。
    # @example
    #   Qreki.delta_t(Date.new(2026, 1, 1))
    def delta_t(date)
      Astronomy.correction(centuries(observation_jd(date)))
    end

    # 同じ朔弦望と節気を二つの方式で計算します。標準方式の年を基準にします。
    # @param year [Integer] 新暦年
    # @return [Array<Hash>] 名称、両時刻、差（標準方式から従来方式を引いた秒数）、日付差の有無
    # @example
    #   Qreki.compare_algorithms(2017).select { |row| row[:date_changed] }
    def compare_algorithms(year)
      precise = astronomical_events(year, :precise)
      original = astronomical_events(year, :original).group_by(&:last)
      # Match by event, not array index. A midnight shift can cross New Year.
      precise.map do |time, name|
        old = original[name]&.find { |t, _| (t - time).abs < Astronomy::SECONDS_PER_DAY }&.first
        unless old
          other_year = time.month == 1 ? year - 1 : year + 1
          old = astronomical_events(other_year, :original).find { |t, n| n == name && (t - time).abs < Astronomy::SECONDS_PER_DAY }&.first
        end
        raise RangeError, "unmatched event: #{name} #{time}" unless old

        { name: name, precise: time, original: old, difference_seconds: time - old,
          date_changed: time.to_date != old.to_date }
      end
    end

    # 日本時間の午前0時に近い朔弦望と二十四節気を抽出します。
    # @param year [Integer] 新暦年
    # @param minutes [Numeric] 午前0時の前後何分を含めるか（0〜720）
    # @raise [ArgumentError] 分数または計算方式が範囲外の場合。
    # @param algorithm [Symbol] :precise または :original
    # @return [Array<Hash>] 名称、時刻、最寄りの午前0時からの秒数（前は負）
    # @example
    #   Qreki.near_midnight(2017, minutes: 2)
    def near_midnight(year, minutes: 5, algorithm: :precise)
      raise ArgumentError, "minutes must be in 0..720" unless (0..720).cover?(minutes)

      astronomical_events(year, algorithm).filter_map do |time, name|
        offset = time.hour * 3600 + time.min * 60 + time.sec + time.subsec.to_f
        offset -= Astronomy::SECONDS_PER_DAY if offset >= Astronomy::SECONDS_PER_DAY / 2
        { name: name, time: time, seconds: offset } if offset.abs <= minutes * 60
      end
    end

    # 旧暦の月と日を決めた朔、冬至、中気、閏月の判定過程を返します。
    # @param date [Date,Time,DateTime] 調べる新暦日。時刻は日本時間の日付に変換。
    # @return [Qreki::Explanation] 旧暦日、月初と翌月の朔、冬至、月数、置閏理由と各月の中気
    # @example
    #   Qreki.explain(Date.new(2033, 12, 22)).fetch(:reason)
    def explain(date)
      date = jst_date(date)
      jd = midnight(date).floor
      interval = winter_interval(date.year, date.month, jd, :precise)
      index = interval[:months].rindex { |row| row.first <= jd }
      months = explanation_months(interval)
      current = months.fetch(index)
      leap = interval[:leap_index]
      reason = if leap.nil?
                 :twelve_months
               elsif index == leap
                 :first_without_chuki
               elsif current[:chuki].empty?
                 :leap_already_assigned
               else
                 :contains_chuki
               end
      day = jd - interval[:months][index].first + 1
      lunar = LunarDate.new(current[:year], current[:month], day, uruu: current[:leap])
      Explanation[
        date: date, lunar_date: lunar, reason: reason,
        solstices: interval[:solstices].map { |t| jst_time(t) },
        month_count: months.size, leap_month: leap && months[leap], months: months,
        month: current, day: day,
        saku: month_saku(current[:first_date]), next_saku: month_saku(current[:last_date] + 1)
      ]
    end

    private

    def copy_events(events)
      events.to_h { |time, name| [time.dup, name.dup] }
    end

    def month_saku(date)
      cache = Thread.current[:qreki_month_saku] ||= {}
      return cache[date].dup if cache.key?(date)

      cache.shift if cache.size >= 32
      cache[date] = jst_time(calc_saku(midnight(date) + 2)).freeze
      cache[date].dup
    end

    # Reuse the exact crossings examined by the leap-month search. A month
    # may contain two principal terms, as in November of lunar year 2033.
    def month_terms(interval, index, start, finish)
      instant, angle = interval[:principal].fetch(index) do
        chu_with_longitude(finish.to_f.prev_float, 30, algorithm: :precise)
      end
      terms = {}
      while instant >= start
        terms[jst_time(instant).freeze] = TERMS.fetch(angle.to_i / 15).freeze
        break if instant - start < 28

        instant, angle = chu_with_longitude(instant - 1, 30, algorithm: :precise)
      end
      terms.sort.to_h.freeze
    end

    def explanation_months(interval)
      year = interval[:winter]
      cache = Thread.current[:qreki_evidence] ||= {}
      unless cache.key?(year)
        rows = interval[:months]
        starts = rows.map(&:first) << interval[:limit]
        cache.shift if cache.size >= 4
        cache[year] = rows.each_with_index.map do |(start, y, leap, m), i|
          finish = starts[i + 1]
          { year: y, month: m, leap: leap, first_date: Date.jd(start + 1).freeze,
            last_date: Date.jd(finish).freeze, chuki: month_terms(interval, i, start, finish) }.freeze
        end.freeze
      end
      cache[year].map { |m| m.merge(chuki: copy_events(m[:chuki])) }
    end

    def preceding_saku(date, jd)
      first = calc_saku(jd)
      return first unless date.is_a?(Time) || date.is_a?(DateTime)

      first == jd && jst_time(first) > date.to_time ? calc_saku(jd - 1) : first
    end

    def astronomical_events(year, algorithm)
      (moon_phase_times(year, algorithm: algorithm).to_a +
        solar_term_times(year, algorithm: algorithm).to_a).sort_by(&:first)
    end

    def jst_date(value)
      case value
      when Time then value.getlocal("+09:00").to_date
      when DateTime then value.new_offset("+09:00").to_date
      when Date then value
      else raise ArgumentError, "expected Date, Time or DateTime"
      end
    end

    def observation_jd(date, hour = 12)
      case date
      when Time then Astronomy::UNIX_MIDNIGHT + date.to_r / Astronomy::SECONDS_PER_DAY
      when DateTime then (date.ajd - Astronomy::JD_OFFSET).to_f
      when Date then midnight(date) + hour / 24.0
      else raise ArgumentError, "expected Date, Time or DateTime"
      end
    end

    def jst_time(jd)
      Time.at((jd - Astronomy::UNIX_MIDNIGHT) * Astronomy::SECONDS_PER_DAY).getlocal("+09:00")
    end

    def next_phase(after, index)
      start = observation_jd(after, 0)
      instant = after.is_a?(Time) || after.is_a?(DateTime) ? after.to_time : jst_time(start)
      each_quarter(start.prev_float.floor.to_f, start + 31, :precise, index) do |jd, _|
        event = jst_time(jd)
        return event if event > instant
      end
      raise RangeError, "no phase found"
    end

    # A five-day interval contains at most one 90-degree crossing.
    def each_quarter(start, limit, algorithm, wanted = nil)
      left = start.prev_float
      angle = elongation(left, algorithm)
      while left < limit.prev_float
        right = [left + 5, limit.prev_float].min
        following = elongation(right, algorithm)
        index = following.div(90)
        if angle.div(90) != index && (wanted.nil? || index == wanted)
          jd = if index.zero?
                 calc_saku(right, algorithm: algorithm)
               else
                 solve_phase(left, right, angle - 90*index, following - 90*index, 90*index, algorithm)
               end
          yield jd, index
        end
        left, angle = right, following
      end
    end

    # Keep only immutable boundaries. Never share the mutable public Qrk records.
    def month_bounds(year, month, leap)
      cache = Thread.current[:qreki_month_bounds] ||= {}
      key = [year, month, leap]
      return cache[key] if cache.key?(key)

      # Estimate the middle of the target month, then step across actual
      # month boundaries. The extra month may fall anywhere in the year.
      target = [year, month, leap ? 1 : 0]
      date = Date.new(year, 2, 15) + ((month - 1) * Astronomy::MONTH_ESTIMATE).round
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
      raise ArgumentError, "invalid month" unless month.nil? || (month.is_a?(Integer) && month.between?(1, 12))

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
      (tm - Astronomy::J2000 + 0.5 + JST_TO_UTC) / Astronomy::CENTURY_DAYS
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
      cache = Thread.current[:qreki_elongations] ||= {}
      key = [tm, algorithm]
      return cache[key] if cache.key?(key)

      sun, moon = Astronomy.angles(centuries(tm), algorithm)
      cache.shift if cache.size >= 256
      cache[key] = (moon - sun) % 360
    end
  end
end
