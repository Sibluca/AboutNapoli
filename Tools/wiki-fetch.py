#!/usr/bin/env python3
"""Collects from Wikipedia (it) and Wikimedia Commons the data for candidate places.

Usage: python3 Tools/wiki-fetch.py candidates.tsv output.json [photo_folder]
candidates.tsv: zone <TAB> title of the it.wikipedia article [<TAB> Commons file chosen by hand]

For each article: the start of the text (to write story and summary in our own words), coordinates,
main photo with author and license. Only free licenses are accepted: public domain, CC0, CC BY, CC BY-SA.
With a folder, the photo is downloaded already scaled (1600 px wide).
"""
import json, re, sys, time, urllib.parse, urllib.request, html, os

UA = {"User-Agent": "AboutNapoliDataCuration/1.0 (app curation script)"}

def get(url, params):
    q = urllib.parse.urlencode(params)
    for attempt in range(6):
        try:
            with urllib.request.urlopen(urllib.request.Request(url + "?" + q, headers=UA), timeout=30) as r:
                return json.load(r)
        except Exception as e:
            # Commons sometimes refuses requests that come too close together: wait longer each time.
            time.sleep(5 * (attempt + 1))
    raise RuntimeError("network: " + url)

def clean(text):
    text = re.sub(r"<[^>]+>", "", text or "")
    return html.unescape(text).strip()

FREE = re.compile(r"^(cc0|public domain|pd|cc[- ]by(-sa)?( [0-9.]+)?( [a-z]+)?|attribution|cc by-sa [0-9.]+ [a-z]+|fal)", re.I)

def commons(filename, width=1600):
    data = get("https://commons.wikimedia.org/w/api.php", {
        "action": "query", "format": "json", "titles": "File:" + filename,
        "prop": "imageinfo", "iiprop": "url|extmetadata|size", "iiurlwidth": width})
    page = next(iter(data["query"]["pages"].values()))
    if "imageinfo" not in page:
        return None
    info = page["imageinfo"][0]
    meta = info.get("extmetadata", {})
    lic = clean(meta.get("LicenseShortName", {}).get("value", ""))
    return {
        "file": filename,
        "thumb": info.get("thumburl") or info.get("url"),
        "width": info.get("width"), "height": info.get("height"),
        "page": info.get("descriptionurl"),
        "author": clean(meta.get("Artist", {}).get("value", "")) or clean(meta.get("Credit", {}).get("value", "")),
        "license": lic,
        "licenseUrl": clean(meta.get("LicenseUrl", {}).get("value", "")),
        "free": bool(FREE.match(lic)) and not re.search(r"\b(nc|nd)\b", lic, re.I),
    }

def main():
    src, out = sys.argv[1], sys.argv[2]
    folder = sys.argv[3] if len(sys.argv) > 3 else None
    rows = [l.rstrip("\n").split("\t") for l in open(src, encoding="utf-8") if l.strip() and not l.startswith("#")]
    # Resume from where the last run stopped.
    done = {}
    if os.path.exists(out):
        done = {r["query"]: r for r in json.load(open(out, encoding="utf-8"))}
    results = []
    for row in rows:
        zone, title = row[0], row[1]
        if title in done and not done[title].get("error"):
            results.append(done[title]); continue
        chosen = row[2] if len(row) > 2 and row[2] else None
        d = get("https://it.wikipedia.org/w/api.php", {
            "action": "query", "format": "json", "redirects": 1, "titles": title,
            "prop": "extracts|coordinates|pageimages", "explaintext": 1, "exchars": 2600,
            "piprop": "name"})
        page = next(iter(d["query"]["pages"].values()))
        item = {"zone": zone, "query": title, "title": page.get("title"), "missing": "missing" in page}
        if not item["missing"]:
            item["extract"] = page.get("extract", "")
            c = (page.get("coordinates") or [None])[0]
            item["lat"], item["lon"] = (c["lat"], c["lon"]) if c else (None, None)
            image = chosen or page.get("pageimage")
            try:
                item["photo"] = commons(image) if image else None
            except Exception as e:
                item["photo"], item["error"] = None, str(e)
        results.append(item)
        json.dump(results, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        status = "MISSING" if item["missing"] else ("ok" if item.get("photo") and item["photo"]["free"] else "photo?")
        print(f"{status:7} {zone:12} {title} -> {item.get('title')} | {(item.get('photo') or {}).get('license', '-')}", flush=True)
        time.sleep(1.0)
    json.dump(results, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    if folder:
        os.makedirs(folder, exist_ok=True)
        for item in results:
            p = item.get("photo")
            if not p or not p["free"]:
                continue
            name = re.sub(r"[^a-z0-9]+", "-", item["title"].lower()).strip("-")
            dest = os.path.join(folder, name + os.path.splitext(p["thumb"])[1].split("?")[0].lower())
            if os.path.exists(dest):
                continue
            with urllib.request.urlopen(urllib.request.Request(p["thumb"], headers=UA), timeout=60) as r:
                open(dest, "wb").write(r.read())
            item["local"] = dest
            time.sleep(0.3)
        json.dump(results, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)

if __name__ == "__main__":
    main()
