# frozen_string_literal: true

require "date"
require "qreki/coefficients"

module Qreki
  # Approximate TT - UT in seconds. Espenak/Meeus polynomial segments.
  # https://eclipse.gsfc.nasa.gov/SEhelp/deltatpoly2004.html
  # @private
  module Astronomy
    module_function

    def delta_t(year)
      case year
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
      else
        0.0
      end
    end

    # Dimensions and epochs. See docs/astronomy.md for derivations.
    RAD = Math::PI / 180.0
    ARCSECOND = RAD / (60 * 60)
    SECONDS_PER_DAY = 24 * 60 * 60
    JULIAN_YEAR = 365 + 1.0 / 4
    CENTURY_DAYS = 100 * JULIAN_YEAR
    CENTURY_SECONDS = CENTURY_DAYS * SECONDS_PER_DAY
    J2000 = Date.new(2000, 1, 1).jd.to_f # astronomical JD at noon
    JST_DAYS = Rational(9, 24)
    JD_OFFSET = Rational(1, 2) - JST_DAYS
    UNIX_MIDNIGHT = (Date.new(1970, 1, 1).ajd - JD_OFFSET).to_f
    FIRST_YEAR = 1900
    END_YEAR = 2100
    bounds = [FIRST_YEAR, END_YEAR].map do |year|
      (Date.new(year, 1, 1).ajd - JST_DAYS - J2000) / CENTURY_DAYS
    end
    PRECISE = (bounds.first...bounds.last)

    # Legacy mean angular rates in degrees per Julian century. Both
    # solvers only use the periods as step estimates, never as event dates.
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

    def correction(t)
      # Keep fractional Julian years for the polynomial, including the
      # few hours where a Julian year differs from the civil year.
      delta_t((2000 + 100*t).clamp(FIRST_YEAR.to_f, END_YEAR.to_f.prev_float)) if PRECISE.cover?(t)
    end

    def solar(t, algorithm)
      return Qreki.longitude_sun(t) if algorithm == :original || !PRECISE.cover?(t)

      tt = t + correction(t) / CENTURY_SECONDS
      ((sun(tt) + nutation(tt)) / RAD) % 360
    end

    # One light-time step using geocentric distance at reception (TT).
    def lunar_light_seconds(tt)
      lunar_sum(MOON_DISTANCE, tt) / LIGHT_KM_S
    end

    def lunar_emission(tt)
      tt - lunar_light_seconds(tt) / CENTURY_SECONDS
    end

    def angles(t, algorithm)
      if algorithm == :precise && PRECISE.cover?(t)
        tt = t + correction(t) / CENTURY_SECONDS
        # Common nutation cancels.
        [(sun(tt) / RAD) % 360, (moon(lunar_emission(tt)) / RAD) % 360]
      else
        [Qreki.longitude_sun(t), Qreki.longitude_moon(t)]
      end
    end

    # VSOP87D uses Julian millennia, the other series Julian centuries.
    def earth(series, t)
      value = 0.0
      series.reverse_each do |rows|
        value = value*t + rows.sum { |a, b, c| a * Math.cos(b + c*t) }
      end
      value
    end

    def sun(t)
      radius = earth(EARTH_RADIUS, t / 10.0)
      # Frame offset, precession rate correction and annual aberration.
      correction = (FRAME_OFFSET + PRECESSION_ADJUSTMENT*t + ABERRATION/radius) * ARCSECOND
      earth(EARTH_LONGITUDE, t / 10.0) + Math::PI - correction
    end

    def moon(t)
      precession = t*(LUNAR_PRECESSION + t*(1.112 + t*(0.000077 - 0.00002353*t)))
      longitude = 0.0
      MOON_LONGITUDE.reverse_each do |rows|
        longitude = longitude*t + lunar_sum(rows, t)
      end
      mean = 0.0
      MOON_MEAN.reverse_each { |coefficient| mean = mean*t + coefficient }
      mean + (precession + longitude) * ARCSECOND
    end

    # Geocentric phase angle from the Sun-Earth-Moon triangle.
    def illumination(t, elongation)
      tt = t + correction(t).to_f / CENTURY_SECONDS
      emitted = lunar_emission(tt)
      latitude = lunar_sum(MOON_LATITUDE, emitted) * ARCSECOND
      distance = lunar_sum(MOON_DISTANCE, emitted)
      radius = earth(EARTH_RADIUS, tt / 10.0) * AU_KM
      cosine = Math.cos(latitude) * Math.cos(elongation * RAD)
      sine = Math.sqrt([0.0, 1 - cosine*cosine].max)
      phase = Math.atan2(radius*sine, distance - radius*cosine)
      (1 + Math.cos(phase)) / 2
    end

    def lunar_sum(rows, t)
      rows.sum { |a, b, c, d, e, f| a * Math.sin(b + t*(c + t*(d + t*(e + t*f)))) }
    end

    def nutation(t)
      d = (297.85036 + t*(445267.11148 + t*(-0.0019142 + t/189474))) * RAD
      m = (357.52772 + t*(35999.05034 + t*(-0.0001603 - t/300000))) * RAD
      n = (134.96298 + t*(477198.867398 + t*(0.0086972 + t/56250))) * RAD
      f = (93.27191 + t*(483202.017538 + t*(-0.0036825 + t/327270))) * RAD
      o = (125.04452 + t*(-1934.136261 + t*(0.0020708 + t/450000))) * RAD
      sum = NUTATION.sum do |a, b, c, g, h, s, u|
        (s + t*u) * Math.sin(a*d + b*m + c*n + g*f + h*o)
      end
      sum * ARCSECOND * 0.0001
    end
  end
end
