#!/usr/bin/env python3
"""Импорт полного каталога NASA Exoplanet Archive (pscomppars) в data/exoplanets.json.

Запуск: python3 tools/import_exoplanets.py [input.csv]
По умолчанию скачивает актуальные данные с TAP-сервера NASA.
"""
import csv
import io
import json
import math
import os
import sys
import zlib
import urllib.request

TAP_URL = (
    "https://exoplanetarchive.ipac.caltech.edu/TAP/sync?query="
    "select+pl_name,hostname,pl_rade,pl_bmasse,pl_orbper,pl_eqt,st_teff,st_rad,st_mass,sy_dist,disc_year+"
    "from+pscomppars&format=csv"
)
PC_TO_LY = 3.26156
RSUN_AU = 0.00465047


def fnum(v):
    try:
        if v is None or v == "":
            return None
        x = float(v)
        if math.isnan(x) or math.isinf(x):
            return None
        return x
    except (TypeError, ValueError):
        return None


def temp_color(t):
    stops = [
        (2000, (1.0, 0.38, 0.22)),
        (3000, (1.0, 0.55, 0.35)),
        (4500, (1.0, 0.75, 0.55)),
        (5778, (1.0, 0.95, 0.85)),
        (7500, (1.0, 0.97, 0.95)),
        (10000, (0.8, 0.86, 1.0)),
        (30000, (0.65, 0.75, 1.0)),
    ]
    if t <= stops[0][0]:
        return stops[0][1]
    for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
        if t0 <= t <= t1:
            k = (t - t0) / (t1 - t0)
            return tuple(c0[i] + (c1[i] - c0[i]) * k for i in range(3))
    return stops[-1][1]


def star_class(t):
    if t >= 30000:
        return "O-звезда"
    if t >= 10000:
        return "B-звезда"
    if t >= 7500:
        return "A-звезда"
    if t >= 6000:
        return "F-звезда"
    if t >= 5200:
        return "G-жёлтая звезда"
    if t >= 3700:
        return "K-оранжевый карлик"
    return "M-красный карлик"


def orbit_a_au(period_d, star_mass):
    if period_d is None or period_d <= 0:
        return None
    p_yr = period_d / 365.25
    m = star_mass if star_mass else 1.0
    return (m * p_yr * p_yr) ** (1.0 / 3.0)


def eq_temp_k(teff, rad_sun, a_au):
    if teff is None or rad_sun is None or a_au is None or a_au <= 0:
        return None
    r_au = rad_sun * RSUN_AU
    return teff * math.sqrt(r_au / (2.0 * a_au))


def clamp(x, lo, hi):
    return max(lo, min(hi, x))


def palette_for(temp_c, radius, landable):
    """Детальная палитра поверхности для посадочных миров."""
    if not landable:
        return {}
    if temp_c > 600:
        return {
            "color": [0.5, 0.2, 0.1], "sea": -1.0, "ice_lat": 0.99,
            "atmo": 0.3, "clouds": 0.0, "pressure": 0.0, "lava_glow": 0.8,
        }
    if temp_c > 100:
        return {
            "color": [0.62, 0.36, 0.25], "sea": -1.0, "ice_lat": 0.95,
            "atmo": 0.4, "clouds": 0.2, "pressure": 0.3,
        }
    if temp_c >= -80:
        # Умеренный климат: океаны/земля, ледяные шапки по температуре.
        ice_lat = clamp(0.95 - (temp_c + 50) * 0.002, 0.45, 0.95)
        water_world = radius >= 1.3
        sea = 0.55 if water_world else 0.42
        pressure = 1.0 if radius >= 1.2 else 0.5
        hue = (zlib.crc32(str(radius).encode()) % 100) / 100.0
        color = [0.22 + 0.1 * hue, 0.42 + 0.1 * hue, 0.85 - 0.15 * hue]
        return {
            "color": color, "sea": sea, "ice_lat": ice_lat,
            "atmo": 0.8 if pressure >= 1.0 else 0.5,
            "clouds": 0.55 if sea >= 0.4 else 0.3, "pressure": pressure,
        }
    # Холодные миры: ледяные шапки и возможный подлёдный океан.
    sea = 0.45 if radius >= 1.0 else -1.0
    return {
        "color": [0.6, 0.65, 0.75], "sea": sea, "ice_lat": 0.35,
        "atmo": 0.5 if radius >= 1.2 else 0.2, "clouds": 0.4,
        "pressure": 0.5 if radius >= 1.2 else 0.1,
    }


def gas_palette(temp_c):
    if temp_c > 400:
        return {"color": [0.8, 0.45, 0.25], "band_a": [0.9, 0.6, 0.35], "band_b": [0.6, 0.3, 0.18], "band_c": [0.95, 0.75, 0.5]}
    if temp_c > -80:
        return {"color": [0.6, 0.6, 0.65], "band_a": [0.7, 0.7, 0.75], "band_b": [0.45, 0.45, 0.52], "band_c": [0.8, 0.8, 0.85]}
    return {"color": [0.4, 0.55, 0.8], "band_a": [0.5, 0.65, 0.85], "band_b": [0.3, 0.42, 0.65], "band_c": [0.65, 0.78, 0.9]}


def main():
    if len(sys.argv) > 1:
        path = sys.argv[1]
        text = open(path, encoding="utf-8").read()
    else:
        print("Downloading NASA Exoplanet Archive…")
        text = urllib.request.urlopen(TAP_URL, timeout=120).read().decode("utf-8")

    rows = list(csv.DictReader(io.StringIO(text)))
    print(f"Rows: {len(rows)}")

    stars = {}
    planets = []
    for row in rows:
        name = row["pl_name"]
        host = row["hostname"]
        teff = fnum(row.get("st_teff"))
        rad = fnum(row.get("st_rad"))
        smass = fnum(row.get("st_mass"))
        dist_pc = fnum(row.get("sy_dist"))
        if host not in stars:
            t = teff if teff else 5778.0
            stars[host] = {
                "id": host, "name": host, "type": star_class(t),
                "ly": round(dist_pc * PC_TO_LY, 2) if dist_pc else 0.0,
                "temp_k": round(t, 1), "radius_sun": rad if rad else 1.0,
                "color": list(temp_color(t)),
            }
        st = stars[host]

        radius = fnum(row.get("pl_rade"))
        mass = fnum(row.get("pl_bmasse"))
        if radius is None and mass is not None:
            radius = clamp(mass ** 0.27, 0.3, 20.0)
        if radius is None:
            radius = 1.5
        if mass is None:
            mass = radius ** 3.5 if radius < 2.0 else radius * 10.0
        gravity = clamp(mass / (radius * radius), 0.05, 25.0)

        period = fnum(row.get("pl_orbper"))
        a_au = orbit_a_au(period, smass)
        t_eq = fnum(row.get("pl_eqt"))
        if t_eq is None:
            t_eq = eq_temp_k(teff, rad, a_au)
        if t_eq is None:
            t_eq = 250.0
        t_eq = clamp(t_eq, 50.0, 3000.0)
        temp_c = t_eq - 273.15

        if radius < 1.8:
            ptype = "rock"
        elif radius < 4.0:
            ptype = "subneptune"
        elif t_eq < 150:
            ptype = "ice"
        else:
            ptype = "gas"
        if temp_c > 1000 and radius < 2.0:
            ptype = "lava"
        landable = ptype in ("rock", "lava")

        p = {
            "id": name.lower().replace(" ", "_"),
            "name": name, "star": host, "type": ptype,
            "radius": round(radius, 4), "gravity": round(gravity, 4),
            "mass": round(mass, 4),
            "day_h": 0.0 if (a_au and a_au < 0.2) else 24.0,
            "tilt": 0.0, "temp_c": round(temp_c, 1), "albedo": 0.3,
            "pressure": 0.0, "clouds": 0.0, "atmo": 0.5,
            "color": [0.5, 0.5, 0.5], "sea": -1.0, "ice_lat": 0.8,
            "year_d": round(period, 3) if period else 365.0,
            "au": round(a_au, 5) if a_au else 0.0,
            "ly": st["ly"], "moons": 0,
            "seed": zlib.crc32(name.encode()) % 100000,
        }
        if landable:
            p.update(palette_for(temp_c, radius, True))
            p["desc"] = (
                f"Посадочный мир. Подтверждена NASA ({row.get('disc_year') or 'н/д'}). "
                f"R={radius:.2f} R⊕, орбита {p['year_d']:.1f} сут, T={temp_c:.0f}°C."
            )
        else:
            p.update(gas_palette(temp_c))
            p["atmo"] = 1.0
            p["desc"] = (
                f"Газовый/суб-нептун, посадка невозможна. NASA ({row.get('disc_year') or 'н/д'}). "
                f"R={radius:.2f} R⊕, T={temp_c:.0f}°C."
            )
        planets.append(p)

    out = {"stars": list(stars.values()), "planets": planets}
    os.makedirs("data", exist_ok=True)
    with open("data/exoplanets.json", "w", encoding="utf-8") as fh:
        json.dump(out, fh, ensure_ascii=False, separators=(",", ":"))
    landable = sum(1 for p in planets if p["type"] in ("rock", "lava"))
    print(f"Stars: {len(stars)}, planets: {len(planets)}, landable: {landable}")
    print(f"Size: {os.path.getsize('data/exoplanets.json') / 1e6:.2f} MB")


if __name__ == "__main__":
    main()
