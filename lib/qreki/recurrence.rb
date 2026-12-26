# frozen_string_literal: true

module Qreki
  class << self
    # Lunar years in, Gregorian dates out. Only actual occurrences by default.
    def occurrences(month, day, years:, uruu: false, leap_month: :skip, missing_day: :skip)
      validate_recurrence(month, day, uruu, leap_month, missing_day)
      years.filter_map { |year| occurrence(year, month, day, uruu, leap_month, missing_day) }
    end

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
