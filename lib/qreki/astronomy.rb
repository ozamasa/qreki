# frozen_string_literal: true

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

    # Apparent solar longitude. Leading nutation terms (arcseconds)
    # and the annual aberration correction, Meeus ch. 22 and 25.
    def solar(t, algorithm)
      year = 2000 + 100*t
      return Qreki.longitude_sun(t) if algorithm == :original || !(1900...2100).cover?(year)

      tt = t + delta_t(year) / (86_400 * 36_525)
      node = (125.04452 - 1934.136261*tt) * RAD_PER_DEGREE
      sun = (280.4665 + 36000.7698*tt) * RAD_PER_DEGREE
      moon = (218.3165 + 481267.8813*tt) * RAD_PER_DEGREE
      nutation = -17.20*Math.sin(node) - 1.32*Math.sin(2*sun) -
                 0.23*Math.sin(2*moon) + 0.21*Math.sin(2*node)
      (Qreki.longitude_sun(tt) + (nutation - 20.4898)/3600) % 360
    end

    def angles(t, algorithm)
      year = 2000 + 100*t
      if algorithm == :precise && (1900...2100).cover?(year)
        tt = t + delta_t(year) / (86_400 * 36_525)
        # Common nutation cancels in the lunar-solar difference.
        [(Qreki.longitude_sun(tt) - 20.4898 / 3600) % 360, Qreki.longitude_moon(tt)]
      else
        [Qreki.longitude_sun(t), Qreki.longitude_moon(t)]
      end
    end
  end
end
