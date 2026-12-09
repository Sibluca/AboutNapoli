#!/usr/bin/env python3
# Forme delle zone per la mappa dei Traguardi ("La tua Napoli") → AboutNapoli/Resources/zones.json
#
# Napoli su OpenStreetMap ha solo le 10 municipalità, troppo grandi per le nostre zone: le forme si calcolano dai posti.
#   1. la costa: le linee "natural=coastline" di OpenStreetMap (© i suoi contributori, ODbL) nel golfo
#      (riquadro 40.48,13.80 – 40.98,14.62), scaricate da Overpass con "out geom" in uno o più file JSON,
#      diventano la terraferma più le isole;
#   2. intorno a ogni posto un cerchio (più grande dove i posti della zona sono sparsi), uniti e arrotondati;
#   3. ogni zona resta nelle celle di Voronoi dei suoi posti, così le zone vicine si toccano senza sovrapporsi;
#   4. si taglia sulla terraferma, si tolgono i filamenti stretti e le briciole, e ogni posto resta dentro la sua zona.
#
# Serve shapely 2 (per esempio: python3 -m venv venv && venv/bin/pip install "shapely<2.1"):
#   venv/bin/python Tools/zone-shapes.py AboutNapoli/Resources/places.json <cartella con i JSON della costa> AboutNapoli/Resources/zones.json
# Quando si aggiungono posti in una zona nuova o lontana dalle altre, va rilanciato.

import glob
import json
import math
import statistics
import sys

from shapely import affinity
from shapely.geometry import LineString, MultiPoint, MultiPolygon, Point, Polygon, box
from shapely.ops import linemerge, split, unary_union, voronoi_diagram

LAT0 = 40.8
KX = 111.32 * math.cos(math.radians(LAT0)) * 1000  # metri per grado di longitudine
KY = 110.57 * 1000                                  # metri per grado di latitudine


def to_m(lon, lat):
    return ((lon - 14.25) * KX, (lat - LAT0) * KY)


def to_ll(x, y):
    return (x / KX + 14.25, y / KY + LAT0)


def geom_to_m(g):
    return affinity.affine_transform(g, [KX, 0, 0, KY, -14.25 * KX, -LAT0 * KY])


def build_land(folder):
    """Terraferma e isole del golfo dalle linee di costa."""
    ways = {}
    for path in glob.glob(folder + '/*.json'):
        for element in json.load(open(path)).get('elements', []):
            if 'geometry' in element:
                ways[element['id']] = [(p['lon'], p['lat']) for p in element['geometry']]
    merged = linemerge([LineString(c) for c in ways.values()])
    lines = list(merged.geoms) if hasattr(merged, 'geoms') else [merged]
    islands = [Polygon(line) for line in lines if line.is_closed]
    mainland = max((line for line in lines if not line.is_closed), key=lambda line: line.length)
    pieces = split(box(13.80, 40.48, 14.62, 40.98), mainland)
    naples = Point(14.25, 40.85)
    return unary_union([p for p in pieces.geoms if p.contains(naples)] + [i for i in islands if i.is_valid])


def median_neighbour(points):
    if len(points) < 2:
        return 800
    return statistics.median(min(a.distance(b) for j, b in enumerate(points) if j != i) for i, a in enumerate(points))


def keep_parts(geometry, minimum):
    if geometry.geom_type == 'GeometryCollection':
        geometry = unary_union([g for g in geometry.geoms if g.geom_type in ('Polygon', 'MultiPolygon')])
    if geometry.geom_type != 'MultiPolygon':
        return geometry
    parts = sorted(geometry.geoms, key=lambda g: -g.area)
    keep = [g for g in parts if g.area > minimum] or parts[:1]
    return MultiPolygon(keep) if len(keep) > 1 else keep[0]


def main(places_path, coast_folder, out_path):
    places = json.load(open(places_path))
    land = geom_to_m(build_land(coast_folder)).buffer(0)

    points = [(p['zone'], Point(*to_m(p['longitude'], p['latitude']))) for p in places]
    cells = list(voronoi_diagram(MultiPoint([pt for _, pt in points]), envelope=land.envelope.buffer(5000)).geoms)

    def cell_of(pt):
        for cell in cells:
            if cell.contains(pt):
                return cell
        return min(cells, key=lambda cell: cell.distance(pt))

    zones = {}
    for zone, pt in points:
        zones.setdefault(zone, []).append(pt)

    shapes = {}
    for zone, pts in zones.items():
        radius = max(320, min(1400, 0.9 * median_neighbour(pts)))
        region = unary_union([cell_of(pt) for pt in pts])
        blobs = unary_union([pt.buffer(radius, 24) for pt in pts])
        smooth = blobs.buffer(radius * 0.8, 16).buffer(-radius * 0.8, 16)       # chiusura: unisce e arrotonda
        territory = smooth.intersection(region).intersection(land)
        territory = territory.buffer(-70, 8).buffer(70, 8).buffer(0)             # apertura: via i filamenti
        shapes[zone] = keep_parts(territory, 60000).simplify(25, preserve_topology=True)

    # Ogni posto dentro la sua zona: un cerchietto che resta nella cella del posto.
    for zone, pts in zones.items():
        dots = unary_union([pt.buffer(90, 12).intersection(cell_of(pt)) for pt in pts])
        shapes[zone] = keep_parts(shapes[zone].union(dots).buffer(0), 15000).simplify(20, preserve_topology=True)

    features = []
    for zone, shape in sorted(shapes.items()):
        polygons = list(shape.geoms) if shape.geom_type == 'MultiPolygon' else [shape]
        rings = []
        for polygon in polygons:
            outer = [to_ll(x, y) for x, y in polygon.exterior.coords]
            rings.append({'outer': [[round(lat, 5), round(lon, 5)] for lon, lat in outer], 'holes': []})
        label = max(polygons, key=lambda g: g.area).representative_point()
        lon, lat = to_ll(label.x, label.y)
        features.append({'zone': zone, 'label': [round(lat, 5), round(lon, 5)], 'polygons': rings})
    json.dump(features, open(out_path, 'w'), separators=(',', ':'))
    print(f'{len(features)} zone → {out_path}')


if __name__ == '__main__':
    main(*sys.argv[1:4])
