# frozen_string_literal: true

module Qreki
  # 旧暦年を指定し、閏月を含む月の一覧や年の日数を取得します。
  # @param year [Integer] 旧暦年
  # @return [Qreki::LunarYear] 旧暦年を指定し、閏月を含む月の一覧や年の日数を取得します。
  # @raise [RangeError] 月の並びに矛盾がある場合。
  # @example
  #   Qreki.lunar_year(2033).days
  def self.lunar_year(year)
    LunarYear.new(year)
  end

  # 通常月と閏月を区別して、旧暦のひと月を取得します。
  # @param year [Integer] 旧暦年
  # @param month [Integer] 月（1〜12）
  # @param uruu [Boolean] 閏月なら true。通常月は false。
  # @return [Qreki::LunarMonth] 通常月と閏月を区別して、旧暦のひと月を取得します。
  # @raise [ArgumentError] 対象の旧暦日付が存在しない場合。
  # @example
  #   Qreki.lunar_month(2033, 11, uruu: true).days
  def self.lunar_month(year, month, uruu: false)
    LunarMonth.new(year, month, uruu: uruu)
  end

  # 旧暦の年月日が存在するかを調べます。
  # @param year [Integer] 旧暦年
  # @param month [Integer] 月（1〜12）
  # @param day [Integer] 日
  # @param uruu [Boolean] 閏月なら true。通常月は false。
  # @return [Boolean] 旧暦の年月日が存在するかを調べます。
  # @example
  #   Qreki.valid_date?(2033, 11, 30, uruu: true)
  def self.valid_date?(year, month, day, uruu: false)
    to_date(year, month, day, uruu: uruu)
    true
  rescue ArgumentError
    false
  end

  # 旧暦の元日から大晦日までを表します。各月を暦順に列挙できます。
  class LunarYear
    include Enumerable
    # 各月を旧暦年の先頭から順に渡します。ブロックを省略すると列挙子を返します。
    # @yieldparam item [Qreki::LunarMonth] 列挙中の値
    # @return [Enumerator, self] 各月を旧暦年の先頭から順に渡します。ブロックを省略すると列挙子を返します。
    # @example
    #   Qreki.lunar_year(2033).each.first
    def each(&block)
      return enum_for(:each) { months.size } unless block

      months.each(&block)
      self
    end
    # 旧暦の年を返します。
    # @return [Integer] 旧暦の年
    # @example
    #   Qreki.lunar_year(2033).year
    attr_reader :year
    # 閏月を含む全月の一覧を返します。
    # @return [Array<Qreki::LunarMonth>] 閏月を含む全月の一覧
    # @example
    #   Qreki.lunar_year(2033).months
    attr_reader :months
    # 初日の新暦日を返します。
    # @return [Date] 初日の新暦日
    # @example
    #   Qreki.lunar_year(2033).first_date
    attr_reader :first_date
    # 最終日の新暦日を返します。
    # @return [Date] 最終日の新暦日
    # @example
    #   Qreki.lunar_year(2033).last_date
    attr_reader :last_date

    # 旧暦の元日から大晦日までを表します。各月を暦順に列挙できます。
    # @param year [Integer] 旧暦年
    # @return [Qreki::LunarYear] 旧暦の元日から大晦日までを表します。各月を暦順に列挙できます。
    # @raise [RangeError] 月の並びに矛盾がある場合。
    # @example
    #   Qreki::LunarYear.new(2033)
    def initialize(year)
      @year = year
      @first_date = Qreki.to_date(year, 1, 1)
      @last_date = Qreki.to_date(year + 1, 1, 1) - 1
      @months = []
      cursor = first_date
      while cursor <= last_date
        q = Qreki.calc_from_date(cursor)
        month = LunarMonth.new(year, q.month, uruu: q.uruu)
        raise RangeError, "inconsistent lunar month at #{cursor}" unless month.first_date == cursor

        @months << month
        cursor = month.last_date + 1
      end
      @months.freeze
      freeze
    end

    # 閏月の月番号です。閏月がない年は nil です。
    # @return [Integer, nil] 閏月の月番号です。閏月がない年は nil です。
    # @example
    #   Qreki.lunar_year(2033).leap_month
    def leap_month = months.find(&:leap?)&.month
    # 閏月を含む旧暦年かを判定します。
    # @return [Boolean] 閏月を含む旧暦年かを判定します。
    # @example
    #   Qreki.lunar_year(2033).leap?
    def leap? = !leap_month.nil?
    # 閏月を含めた旧暦年の日数です。
    # @return [Integer] 閏月を含めた旧暦年の日数です。
    # @example
    #   Qreki.lunar_year(2033).days
    def days = (last_date - first_date).to_i + 1
  end

  # 旧暦のひと月です。朔、月の大小、中気を調べたり、各日を列挙したりできます。
  class LunarMonth
    include Enumerable

    # 各日を月初から順に渡します。ブロックを省略すると列挙子を返します。
    # @yieldparam item [Qreki::LunarDate] 列挙中の値
    # @return [Enumerator, self] 各日を月初から順に渡します。ブロックを省略すると列挙子を返します。
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).each.first
    def each
      return enum_for(:each) { days } unless block_given?

      1.upto(days) { |day| yield LunarDate.new(year, month, day, uruu: leap?) }
      self
    end
    # 旧暦の年を返します。
    # @return [Integer] 旧暦の年
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).year
    attr_reader :year
    # 旧暦の月番号を返します。
    # @return [Integer] 旧暦の月番号
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).month
    attr_reader :month
    # 初日の新暦日を返します。
    # @return [Date] 初日の新暦日
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).first_date
    attr_reader :first_date
    # 最終日の新暦日を返します。
    # @return [Date] 最終日の新暦日
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).last_date
    attr_reader :last_date
    # ひと月の日数を返します。
    # @return [Integer] ひと月の日数
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).days
    attr_reader :days

    # 旧暦のひと月です。朔、月の大小、中気を調べたり、各日を列挙したりできます。
    # @param year [Integer] 旧暦年
    # @param month [Integer] 月（1〜12）
    # @param uruu [Boolean] 閏月なら true。通常月は false。
    # @return [Qreki::LunarMonth] 旧暦のひと月です。朔、月の大小、中気を調べたり、各日を列挙したりできます。
    # @raise [ArgumentError] 対象の旧暦日付が存在しない場合。
    # @example
    #   Qreki::LunarMonth.new(2033, 11, uruu: true)
    def initialize(year, month, uruu: false)
      @first_date = Qreki.to_date(year, month, 1, uruu: uruu)
      @year, @month, @uruu = year, month, uruu
      @days = Qreki.calc_from_date(first_date + 29).day == 1 ? 29 : 30
      @last_date = first_date + days - 1
      freeze
    end

    # 閏月かを判定します。
    # @return [Boolean] 閏月かを判定します。
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).leap?
    def leap? = @uruu
    alias uruu? leap?
    # 30日ある大の月かを判定します。
    # @return [Boolean] 30日ある大の月かを判定します。
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).large?
    def large? = days == 30
    # 29日ある小の月かを判定します。
    # @return [Boolean] 29日ある小の月かを判定します。
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).small?
    def small? = days == 29
    # 睦月、如月などの和風月名を返します。
    # @return [String] 睦月、如月などの和風月名を返します。
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).month_name
    def month_name = MONTHS.fetch(month - 1)
    # 月初の朔の推算時刻です。日本時間で返します。
    # @return [Time] 月初の朔の推算時刻です。日本時間で返します。
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).saku
    def saku = conjunction(first_date)
    # 次の旧暦月の朔の推算時刻です。日本時間で返します。
    # @return [Time] 次の旧暦月の朔の推算時刻です。日本時間で返します。
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).next_saku
    def next_saku = conjunction(last_date + 1)

    # Membership follows the civil day in Japan, including the whole first day.

    # この月に含まれる中気を新暦日ごとに返します。0件や2件の場合もあります。
    # @return [Hash{Date => String}] この月に含まれる中気を新暦日ごとに返します。0件や2件の場合もあります。
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).chuki
    def chuki
      (first_date..last_date).each_with_object({}) do |date, events|
        name = Qreki.sekki(date.year, date.month, date.day)
        index = TERMS.index(name)
        events[date] = name if index && index.even?
      end
    end

    # 2033年の特例は :leap_november_2033、それ以外の閏月は :no_chuki、通常月は :regular です。
    # @return [Symbol] 2033年の特例は :leap_november_2033、それ以外の閏月は :no_chuki、通常月は :regular です。
    # @example
    #   Qreki.lunar_month(2033, 11, uruu: true).rule
    def rule
      return :leap_november_2033 if year == 2033 && (8..11).cover?(month)

      leap? ? :no_chuki : :regular
    end

    private

    def midnight(date)
      Qreki.ymdt2jd(date.year, date.month, date.day, 0, 0, 0)
    end

    def conjunction(date)
      start = midnight(date)
      seconds = (Qreki.calc_saku(start + 2) - start) * 86_400
      Time.new(date.year, date.month, date.day, 0, 0, 0, "+09:00") + seconds.round
    end
  end

  # 旧暦の日付を表す変更不能な値です。新暦との相互変換、比較、日付演算に使います。
  class LunarDate
    include Comparable
    # 旧暦の年を返します。
    # @return [Integer] 旧暦の年
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).year
    attr_reader :year
    # 旧暦の月番号を返します。
    # @return [Integer] 旧暦の月番号
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).month
    attr_reader :month
    # 旧暦の日を返します。
    # @return [Integer] 旧暦の日
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).day
    attr_reader :day
    # 対応する新暦日を返します。
    # @return [Date] 対応する新暦日
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).to_date
    attr_reader :to_date

    # 旧暦の日付を表す変更不能な値です。新暦との相互変換、比較、日付演算に使います。
    # @param year [Integer] 旧暦年
    # @param month [Integer] 月（1〜12）
    # @param day [Integer] 日
    # @param uruu [Boolean] 閏月なら true。通常月は false。
    # @return [Qreki::LunarDate] 旧暦の日付を表す変更不能な値です。新暦との相互変換、比較、日付演算に使います。
    # @raise [ArgumentError] 対象の旧暦日付が存在しない場合。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30)
    def initialize(year, month, day, uruu: false)
      @to_date = Qreki.to_date(year, month, day, uruu: uruu)
      @year, @month, @day, @uruu = year, month, day, uruu
      freeze
    end

    # 新暦の日付を旧暦の日付に変換します。
    # @param date [Date] 新暦の日付
    # @return [Qreki::LunarDate] 新暦の日付を旧暦の日付に変換します。
    # @example
    #   Qreki::LunarDate.from_date(Date.new(2033, 12, 22))
    def self.from_date(date)
      q = Qreki.calc_from_date(date)
      new(q.year, q.month, q.day, uruu: q.uruu)
    end

    # 日本時間で今日の旧暦日付を取得します。
    # @return [Qreki::LunarDate] 日本時間で今日の旧暦日付を取得します。
    # @example
    #   Qreki::LunarDate.today
    def self.today
      from_date(Time.now.getlocal("+09:00").to_date)
    end

    # 日本語の年月日を読み取ります。閏月は月番号の直前に「閏」を付けます。
    # @param text [String] 「2033年閏11月1日」形式。月日のゼロ埋めも可。
    # @return [Qreki::LunarDate] 日本語の年月日を読み取ります。閏月は月番号の直前に「閏」を付けます。
    # @raise [ArgumentError] 書式が不正、または日付が存在しない場合。
    # @example
    #   Qreki::LunarDate.parse("2033年閏11月1日")
    def self.parse(text)
      match = /\A(-?\d+)年(閏?)(\d{1,2})月(\d{1,2})日\z/.match(text)
      raise ArgumentError, "invalid lunar date format" unless match

      new(match[1].to_i, match[3].to_i, match[4].to_i, uruu: match[2] == "閏")
    end

    # 閏月に属する日かを判定します。
    # @return [Boolean] 閏月に属する日かを判定します。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).uruu?
    def uruu? = @uruu
    alias leap? uruu?
    # 睦月、如月などの和風月名を返します。
    # @return [String] 睦月、如月などの和風月名を返します。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).month_name
    def month_name = MONTHS.fetch(month - 1)
    # 旧暦の年月日を閏月の印付きで表示します。
    # @return [String] 旧暦の年月日を閏月の印付きで表示します。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).to_s
    def to_s = "#{year}年#{'閏' if uruu?}#{month}月#{day}日"

    # 旧暦専用の書式で年月日を表示します。
    # @param pattern [String] %Y は年、%L は閏または空文字、%m と %d は月日、%% は %。
    # @return [String] 旧暦専用の書式で年月日を表示します。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).strftime("%Y年%L%m月%d日")
    def strftime(pattern)
      tokens = { "%Y" => year.to_s, "%L" => uruu? ? "閏" : "",
                 "%m" => format("%02d", month), "%d" => format("%02d", day), "%%" => "%" }
      pattern.gsub(/%[YLmd%]/, tokens)
    end

    # 日付順に比較します。相手が旧暦日付以外なら nil です。
    # @param other [Object] 比較する値
    # @return [Integer, nil] 日付順に比較します。相手が旧暦日付以外なら nil です。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).<=>(Qreki::LunarDate.today)
    def <=>(other)
      to_date <=> other.to_date if other.is_a?(LunarDate)
    end

    # 同じ旧暦日付なら true を返します。
    # @param other [Object] 比較する値
    # @return [Boolean] 同じ旧暦日付なら true を返します。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).eql?(Qreki::LunarDate.today)
    def eql?(other) = other.is_a?(LunarDate) && to_date == other.to_date
    # ハッシュキーとして使うための値を返します。
    # @return [Integer] ハッシュキーとして使うための値を返します。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).hash
    def hash = to_date.hash

    # 整数日を加えた日付を返します。
    # @param days [Integer] 加える日数。負数も指定可能。
    # @return [Qreki::LunarDate] 整数日を加えた日付を返します。
    # @raise [TypeError] 未対応の型を渡した場合。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30) + 7
    def +(days)
      raise TypeError, "expected integer days" unless days.is_a?(Integer)

      self.class.from_date(to_date + days)
    end

    # 整数日を引くと日付、旧暦日付を引くと符号付きの差日数を返します。
    # @param other [Integer,Qreki::LunarDate] 引く日数または日付
    # @return [Qreki::LunarDate, Integer] 整数日を引くと日付、旧暦日付を引くと符号付きの差日数を返します。
    # @raise [TypeError] 未対応の型を渡した場合。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30) - 7
    def -(other)
      return (to_date - other.to_date).to_i if other.is_a?(LunarDate)
      raise TypeError, "expected integer days or LunarDate" unless other.is_a?(Integer)

      self + (-other)
    end

    # 指定した日数だけ進めます。
    # @param n [Integer] 移動量。負数で逆方向に移動。
    # @return [Qreki::LunarDate] 指定した日数だけ進めます。
    # @raise [TypeError] 移動量が整数でない場合。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).next_day(2)
    def next_day(n = 1) = self + count(n)
    alias succ next_day
    # 指定した日数だけ戻します。
    # @param n [Integer] 移動量。負数で逆方向に移動。
    # @return [Qreki::LunarDate] 指定した日数だけ戻します。
    # @raise [TypeError] 移動量が整数でない場合。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).prev_day(2)
    def prev_day(n = 1) = self - count(n)
    # この日が属する旧暦の月初を返します。
    # @return [Qreki::LunarDate] この日が属する旧暦の月初を返します。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).beginning_of_month
    def beginning_of_month = self - (day - 1)
    # この日が属する旧暦の月末を返します。
    # @return [Qreki::LunarDate] この日が属する旧暦の月末を返します。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).end_of_month
    def end_of_month = self.class.from_date(lunar_month.last_date)

    # この日が属する旧暦の元日を返します。
    # @return [Qreki::LunarDate] この日が属する旧暦の元日を返します。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).beginning_of_year
    def beginning_of_year = self.class.new(year, 1, 1)
    # この日が属する旧暦の大晦日を返します。
    # @return [Qreki::LunarDate] この日が属する旧暦の大晦日を返します。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).end_of_year
    def end_of_year = self.class.new(year + 1, 1, 1) - 1
    # 旧暦の元日を1とする年内の通算日です。
    # @return [Integer] 旧暦の元日を1とする年内の通算日です。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).yday
    def yday = self - beginning_of_year + 1
    # この旧暦年の日数です。
    # @return [Integer] この旧暦年の日数です。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).days_in_year
    def days_in_year = end_of_year - beginning_of_year + 1
    # この旧暦月の日数です。
    # @return [Integer] この旧暦月の日数です。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).days_in_month
    def days_in_month = lunar_month.days

    # Count lunations, not month numbers. Clamp only at the final destination.

    # 指定した月数だけ進めます。閏月も数え、移動先に30日がなければ29日に合わせます。
    # @param n [Integer] 移動量。負数で逆方向に移動。
    # @return [Qreki::LunarDate] 指定した月数だけ進めます。閏月も数え、移動先に30日がなければ29日に合わせます。
    # @raise [TypeError] 移動量が整数でない場合。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).next_month(2)
    def next_month(n = 1)
      count(n)
      return self if n.zero?

      target = lunar_month
      n.abs.times do
        boundary = n.positive? ? target.last_date + 1 : target.first_date - 1
        q = Qreki.calc_from_date(boundary)
        target = Qreki.lunar_month(q.year, q.month, uruu: q.uruu)
      end
      in_month(target)
    end
    alias >> next_month

    # 指定した月数だけ戻します。閏月も数え、移動先に30日がなければ29日に合わせます。
    # @param n [Integer] 移動量。負数で逆方向に移動。
    # @return [Qreki::LunarDate] 指定した月数だけ戻します。閏月も数え、移動先に30日がなければ29日に合わせます。
    # @raise [TypeError] 移動量が整数でない場合。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).prev_month(2)
    def prev_month(n = 1) = next_month(-count(n))
    alias << prev_month
    # 指定した年数だけ進めます。同じ閏月がない年は通常月、30日がない月は29日に合わせます。
    # @param n [Integer] 移動量。負数で逆方向に移動。
    # @return [Qreki::LunarDate] 指定した年数だけ進めます。同じ閏月がない年は通常月、30日がない月は29日に合わせます。
    # @raise [TypeError] 移動量が整数でない場合。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).next_year(2)
    def next_year(n = 1) = anniversary(year + count(n))
    # 指定した年数だけ戻します。同じ閏月がない年は通常月、30日がない月は29日に合わせます。
    # @param n [Integer] 移動量。負数で逆方向に移動。
    # @return [Qreki::LunarDate] 指定した年数だけ戻します。同じ閏月がない年は通常月、30日がない月は29日に合わせます。
    # @raise [TypeError] 移動量が整数でない場合。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).prev_year(2)
    def prev_year(n = 1) = next_year(-count(n))

    # 指定した旧暦年の同じ月日を求めます。除外する設定に該当した場合は nil です。
    # @param target [Integer] 移動先の旧暦年
    # @param leap_month [Symbol] 閏月がないとき :skip は除外、:regular は同じ番号の通常月を使用。
    # @param missing_day [Symbol] 30日がないとき :skip は除外、:last_day は29日を使用。
    # @return [Qreki::LunarDate, nil] 指定した旧暦年の同じ月日を求めます。除外する設定に該当した場合は nil です。
    # @raise [ArgumentError] 月日、繰り返しの設定、または年の指定が不正な場合。
    # @example
    #   Qreki::LunarDate.new(2033, 11, 30).anniversary(2034, missing_day: :skip)
    def anniversary(target, leap_month: :regular, missing_day: :last_day)
      date = Qreki.occurrences(month, day, years: [target], uruu: uruu?,
                               leap_month: leap_month, missing_day: missing_day).first
      self.class.from_date(date) if date
    end

    private

    def count(n)
      raise TypeError, "expected an integer" unless n.is_a?(Integer)

      n
    end

    def lunar_month
      Qreki.lunar_month(year, month, uruu: uruu?)
    end

    def in_month(target)
      self.class.new(target.year, target.month, [day, target.days].min, uruu: target.leap?)
    end
  end
end
