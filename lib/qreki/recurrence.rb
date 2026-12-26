# frozen_string_literal: true

module Qreki
  class << self
    # Lunar years in, Gregorian dates out. Only actual occurrences by default.

    # 複数の旧暦年にわたって同じ月日を探します。存在しない日は既定で除きます。
    # @param month [Integer] 月（1〜12）
    # @param day [Integer] 日
    # @param years [Enumerable<Integer>] 対象の旧暦年。指定した順に調べます。
    # @param uruu [Boolean] 閏月なら true。通常月は false。
    # @param leap_month [Symbol] 閏月がないとき :skip は除外、:regular は同じ番号の通常月を使用。
    # @param missing_day [Symbol] 30日がないとき :skip は除外、:last_day は29日を使用。
    # @return [Array<Date>] 複数の旧暦年にわたって同じ月日を探します。存在しない日は既定で除きます。
    # @raise [ArgumentError] 月日、繰り返しの設定、または年の指定が不正な場合。
    # @example
    #   Qreki.occurrences(8, 15, years: 2026..2028)
    def occurrences(month, day, years:, uruu: false, leap_month: :skip, missing_day: :skip)
      validate_recurrence(month, day, uruu, leap_month, missing_day)
      years.filter_map { |year| occurrence(year, month, day, uruu, leap_month, missing_day) }
    end

    # 起点より後に初めて来る旧暦の指定日を探します。期間内に該当しなければ nil です。
    # @param month [Integer] 月（1〜12）
    # @param day [Integer] 日
    # @param after [Date] この新暦日の翌日から検索。省略時は日本時間の今日。
    # @param uruu [Boolean] 閏月なら true。通常月は false。
    # @param leap_month [Symbol] 閏月がないとき :skip は除外、:regular は同じ番号の通常月を使用。
    # @param missing_day [Symbol] 30日がないとき :skip は除外、:last_day は29日を使用。
    # @param within [Integer] 起点を含む旧暦年から調べる年数。正の整数。
    # @return [Date, nil] 起点より後に初めて来る旧暦の指定日を探します。期間内に該当しなければ nil です。
    # @raise [ArgumentError] 月日、繰り返しの設定、または年の指定が不正な場合。 検索年数が正の整数でない場合。
    # @example
    #   Qreki.next_occurrence(8, 15, after: Date.new(2026, 9, 25))
    def next_occurrence(month, day, after: Time.now.getlocal("+09:00").to_date,
                        uruu: false, leap_month: :skip, missing_day: :skip, within: 100)
      validate_recurrence(month, day, uruu, leap_month, missing_day)
      raise ArgumentError, "expected a date" unless after.is_a?(Date)
      raise ArgumentError, "invalid search length" unless within.is_a?(Integer) && within.positive?

      first = calc_from_date(after).year
      within.times do |offset|
        date = occurrence(first + offset, month, day, uruu, leap_month, missing_day)
        return date if date && date > after
      end
      nil
    end

    # 旧暦年の各月に指定した日を新暦で返します。閏月も含め、存在しない日は既定で除きます。
    # @param year [Integer] 旧暦年
    # @param day [Integer] 日
    # @param missing_day [Symbol] 30日がないとき :skip は除外、:last_day は29日を使用。
    # @param include_leap [Boolean] 閏月も含める場合は true。
    # @return [Array<Date>] 旧暦年の各月に指定した日を新暦で返します。閏月も含め、存在しない日は既定で除きます。
    # @raise [ArgumentError] 月日、繰り返しの設定、または年の指定が不正な場合。
    # @example
    #   Qreki.monthly(2033, day: 30, missing_day: :last_day)
    def monthly(year, day:, missing_day: :skip, include_leap: true)
      validate_recurrence(1, day, false, :skip, missing_day)
      raise ArgumentError, "invalid include_leap" unless [true, false].include?(include_leap)

      lunar_year(year).filter_map do |month|
        next if month.leap? && !include_leap

        day_in_month(month, day, missing_day)
      end
    end

    private

    def validate_recurrence(month, day, leap, leap_month, missing_day)
      raise ArgumentError, "invalid month" unless month.is_a?(Integer) && month.between?(1, 12)
      raise ArgumentError, "invalid day" unless day.is_a?(Integer) && day.between?(1, 30)
      raise ArgumentError, "invalid uruu" unless [true, false].include?(leap)
      raise ArgumentError, "invalid leap_month" unless %i[regular skip].include?(leap_month)
      raise ArgumentError, "invalid missing_day" unless %i[last_day skip].include?(missing_day)
    end

    def occurrence(year, month, day, leap, leap_month, missing_day)
      raise ArgumentError, "invalid year" unless year.is_a?(Integer)

      if leap && !valid_date?(year, month, 1, uruu: true)
        return if leap_month == :skip

        leap = false
      end
      day_in_month(lunar_month(year, month, uruu: leap), day, missing_day)
    end

    def day_in_month(month, day, missing_day)
      return if day > month.days && missing_day == :skip

      month.first_date + ([day, month.days].min - 1)
    end
  end
end
