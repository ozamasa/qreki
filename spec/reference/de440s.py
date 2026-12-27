"""Regenerate the offline TT reference with Skyfield 1.55 and numpy.
Usage: python3 spec/reference/de440s.py /path/to/de440s.bsp
Source: https://ssd.jpl.nasa.gov/ftp/eph/planets/bsp/de440s.bsp
"""
import hashlib
from pathlib import Path
import sys
import numpy as np
from skyfield.api import load, load_file
from skyfield.framelib import ecliptic_frame

path = Path(sys.argv[1])
digest = hashlib.sha256(path.read_bytes()).hexdigest()
if digest != 'c1c7feeab882263fc493a9d5a5b2ddd71b54826cdf65d8d17a76126b260a49f2':
    raise ValueError('unexpected DE440s file')
eph = load_file(str(path))
ts = load.timescale(builtin=True)


def longitude(jd, moon):
    earth = eph['earth'].at(ts.tt_jd(jd))

    def apparent(body):
        return earth.observe(eph[body]).apparent().frame_latlon(ecliptic_frame)[1].degrees

    sun = apparent('sun')
    return (apparent('moon') - sun) % 360 if moon else sun


def crossings(moon):
    # Four days advance less than one quadrant and less than one solar term.
    step = 90 if moon else 15
    dates = np.arange(ts.tt(1899, 12, 24).tt, ts.tt(2100, 1, 10).tt, 4.)
    sectors = np.floor(longitude(dates, moon) / step).astype(int)
    idx = np.flatnonzero(np.diff(sectors))
    target = sectors[idx + 1] * step
    jd = dates[idx] + 2
    for _ in range(4):
        value = longitude(jd, moon)
        speed = ((longitude(jd + .001, moon) - value) % 360) * 1000
        jd -= ((value - target + 180) % 360 - 180) / speed
    assert np.max(np.abs((longitude(jd, moon) - target + 180) % 360 - 180)) < 1e-7
    assert np.all((dates[idx] <= jd) & (jd <= dates[idx] + 4))
    times = ts.tt_jd(jd)
    for t, angle, delta in zip(jd, target, times.delta_t):
        if 2415020.125 <= t < 2488069.125:
            yield t, 'M' if moon else 'S', angle, delta


rows = sorted([*crossings(True), *crossings(False)])
with Path(__file__).with_suffix('.txt').open('w', encoding='ascii') as out:
    for t, body, angle, delta in rows:
        print(body, angle, round((t - 2451545) * 86400000), round(delta * 1000), file=out)

# One independent geocentric illumination sample per month at 03 UTC.
from skyfield import almanac
years = np.repeat(np.arange(1900, 2100), 12)
months = np.tile(np.arange(1, 13), 200)
samples = ts.utc(years, months, 15, 3)
values = almanac.fraction_illuminated(eph, 'moon', samples)
np.savetxt(Path(__file__).with_name('illumination.txt'), values, fmt='%.9f')
