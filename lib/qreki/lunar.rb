# frozen_string_literal: true

module Qreki
  def self.lunar_year(year)
    LunarYear.new(year)
  end

  def self.lunar_month(year, month, uruu: false)
    LunarMonth.new(year, month, uruu: uruu)
  end

  def self.valid_date?(year, month, day, uruu: false)
    to_date(year, month, day, uruu: uruu)
    true
  rescue ArgumentError
    false
  end

  class LunarYear
    attr_reader :year, :months, :first_date, :last_date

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

    def leap_month = months.find(&:leap?)&.month
    def leap? = !leap_month.nil?
    def days = (last_date - first_date).to_i + 1
  end

  class LunarMonth
    attr_reader :year, :month, :first_date, :last_date, :days

    def initialize(year, month, uruu: false)
      @first_date = Qreki.to_date(year, month, 1, uruu: uruu)
      @year, @month, @uruu = year, month, uruu
      @days = Qreki.calc_from_date(first_date + 29).day == 1 ? 29 : 30
      @last_date = first_date + days - 1
      freeze
    end

    def leap? = @uruu
    alias uruu? leap?
    def large? = days == 30
    def small? = days == 29
    def month_name = MONTHS.fetch(month - 1)
    def saku = conjunction(first_date)
    def next_saku = conjunction(last_date + 1)

    # Membership follows the civil day in Japan, including the whole first day.
    def chuki
      (first_date..last_date).each_with_object({}) do |date, events|
        name = Qreki.sekki(date.year, date.month, date.day)
        index = TERMS.index(name)
        events[date] = name if index && index.even?
      end
    end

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

  class LunarDate
    include Comparable
    attr_reader :year, :month, :day, :to_date

    def initialize(year, month, day, uruu: false)
      @to_date = Qreki.to_date(year, month, day, uruu: uruu)
      @year, @month, @day, @uruu = year, month, day, uruu
      freeze
    end

    def self.from_date(date)
      q = Qreki.calc_from_date(date)
      new(q.year, q.month, q.day, uruu: q.uruu)
    end

    def self.today
      from_date(Time.now.getlocal("+09:00").to_date)
    end

    def self.parse(text)
      match = /\A(-?\d+)年(閏?)(\d{1,2})月(\d{1,2})日\z/.match(text)
      raise ArgumentError, "invalid lunar date format" unless match

      new(match[1].to_i, match[3].to_i, match[4].to_i, uruu: match[2] == "閏")
    end

    def uruu? = @uruu
    alias leap? uruu?
    def month_name = MONTHS.fetch(month - 1)
    def to_s = "#{year}年#{'閏' if uruu?}#{month}月#{day}日"

    def strftime(pattern)
      tokens = { "%Y" => year.to_s, "%L" => uruu? ? "閏" : "",
                 "%m" => format("%02d", month), "%d" => format("%02d", day), "%%" => "%" }
      pattern.gsub(/%[YLmd%]/, tokens)
    end

    def <=>(other)
      to_date <=> other.to_date if other.is_a?(LunarDate)
    end

    def eql?(other) = other.is_a?(LunarDate) && to_date == other.to_date
    def hash = to_date.hash

    def +(days)
      raise TypeError, "expected integer days" unless days.is_a?(Integer)

      self.class.from_date(to_date + days)
    end

    def -(other)
      return (to_date - other.to_date).to_i if other.is_a?(LunarDate)
      raise TypeError, "expected integer days or LunarDate" unless other.is_a?(Integer)

      self + (-other)
    end

    def next_day = self + 1
    alias succ next_day
    def prev_day = self - 1
    def beginning_of_month = self - (day - 1)
    def end_of_month = self.class.from_date(lunar_month.last_date)

    def next_month
      shift_to(Qreki.calc_from_date(lunar_month.last_date + 1))
    end

    def prev_month
      shift_to(Qreki.calc_from_date(to_date - day))
    end

    def next_year = shift_year(year + 1)
    def prev_year = shift_year(year - 1)

    private

    def lunar_month
      Qreki.lunar_month(year, month, uruu: uruu?)
    end

    def shift_to(q)
      in_month(Qreki.lunar_month(q.year, q.month, uruu: q.uruu))
    end

    def shift_year(target)
      leap = uruu? && Qreki.valid_date?(target, month, 1, uruu: true)
      in_month(Qreki.lunar_month(target, month, uruu: leap))
    end

    def in_month(target)
      self.class.new(target.year, target.month, [day, target.days].min, uruu: target.leap?)
    end
  end
end
