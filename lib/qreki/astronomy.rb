# frozen_string_literal: true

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

    RAD = Math::PI / 180.0
    ARCSECOND = RAD / 3600
    CENTURY_SECONDS = 86_400.0 * 36_525

    # Julian centuries at local midnight JST on Jan 1, 1900 and 2100.
    PRECISE = ((2415020 - 2451544.875) / 36525...(2488069 - 2451544.875) / 36525)

    def correction(t)
      # Keep fractional Julian years for the polynomial, including the
      # few hours where a Julian year differs from the civil year.
      delta_t((2000 + 100*t).clamp(1900.0, 2100.0.prev_float)) if PRECISE.cover?(t)
    end

    def solar(t, algorithm)
      return Qreki.longitude_sun(t) if algorithm == :original || !PRECISE.cover?(t)

      tt = t + correction(t) / CENTURY_SECONDS
      ((sun(tt) + nutation(tt)) / RAD) % 360
    end

    def angles(t, algorithm)
      if algorithm == :precise && PRECISE.cover?(t)
        tt = t + correction(t) / CENTURY_SECONDS
        # Common nutation cancels. Mean lunar light travel time is 1.28 s.
        [(sun(tt) / RAD) % 360, (moon(tt - 1.28 / CENTURY_SECONDS) / RAD) % 360]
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
      correction = (0.09033 + 0.29965*t + 20.4898/radius) * ARCSECOND
      earth(EARTH_LONGITUDE, t / 10.0) + Math::PI - correction
    end

    def moon(t)
      precession = t*(5028.79695 + t*(1.112 + t*(0.000077 - 0.00002353*t)))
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
      emitted = tt - 1.28 / CENTURY_SECONDS
      latitude = lunar_sum(MOON_LATITUDE, emitted) * ARCSECOND
      distance = lunar_sum(MOON_DISTANCE, emitted)
      radius = earth(EARTH_RADIUS, tt / 10.0) * 149_597_870.7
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
