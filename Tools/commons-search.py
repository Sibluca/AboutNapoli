#!/usr/bin/env python3
"""Cerca su Wikimedia Commons foto alternative per un posto, solo con licenza libera.

Uso:
  python3 Tools/commons-search.py cerca "Palazzo Venezia Napoli giardino" cartella [quante]
      scarica anteprime numerate (500 px) in cartella/ e scrive cartella/candidati.json
  python3 Tools/commons-search.py categoria "Piscina Mirabilis" cartella [quante]
      come "cerca", ma prende i file di una categoria di Commons (Category:Piscina Mirabilis): spesso più completa
  python3 Tools/commons-search.py info "Nome_file.jpg"
      stampa in JSON i dati da usare per il credito (autore, licenza, pagina, anteprima 1600 px)

Le licenze accettate sono le stesse di wiki-fetch.py: pubblico dominio, CC0, CC BY, CC BY-SA, FAL.
"""
import json, os, re, sys, time, urllib.parse, urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
UA = {"User-Agent": "AboutNapoliDataCuration/1.0 (app curation script)"}
API = "https://commons.wikimedia.org/w/api.php"
FREE = re.compile(r"^(cc0|public domain|pd|cc[- ]by(-sa)?( [0-9.]+)?( [a-z]+)?|attribution|cc by-sa [0-9.]+ [a-z]+|fal)", re.I)


def get(params):
    q = urllib.parse.urlencode(params)
    for attempt in range(6):
        try:
            with urllib.request.urlopen(urllib.request.Request(API + "?" + q, headers=UA), timeout=30) as r:
                return json.load(r)
        except Exception:
            time.sleep(5 * (attempt + 1))
    raise RuntimeError("rete")


def clean(text):
    import html
    return html.unescape(re.sub(r"<[^>]+>", "", text or "")).strip()


def describe(page, width):
    info = page["imageinfo"][0]
    meta = info.get("extmetadata", {})
    lic = clean(meta.get("LicenseShortName", {}).get("value", ""))
    return {
        "file": page["title"].removeprefix("File:"),
        "thumb": info.get("thumburl") or info["url"],
        "width": info.get("width"), "height": info.get("height"),
        "mime": info.get("mime", ""),
        "page": info.get("descriptionurl"),
        # Se manca l'autore si cita chi ha caricato il file (iiprop=user), come chiede la licenza.
        "author": clean(meta.get("Artist", {}).get("value", "")) or info.get("user", "").split("~")[0] or "Autore sconosciuto",
        "license": lic,
        "licenseUrl": clean(meta.get("LicenseUrl", {}).get("value", "")) or None,
        "free": bool(FREE.match(lic)) and not re.search(r"\b(nc|nd)\b", lic, re.I),
    }


def search(query, folder, limit=16, category=False):
    if category:
        gen = {"generator": "categorymembers", "gcmtitle": "Category:" + query, "gcmtype": "file", "gcmlimit": limit}
    else:
        gen = {"generator": "search", "gsrsearch": query, "gsrnamespace": 6, "gsrlimit": limit}
    data = get({"action": "query", "format": "json", **gen, "prop": "imageinfo",
                "iiprop": "url|extmetadata|size|mime|user", "iiurlwidth": 500})
    pages = sorted(data.get("query", {}).get("pages", {}).values(), key=lambda p: p.get("index", 0))
    os.makedirs(folder, exist_ok=True)
    found = []
    for page in pages:
        if "imageinfo" not in page:
            continue
        item = describe(page, 500)
        # Autori che aggiungono condizioni proprie alla licenza (avvisi, divieti): meglio un'altra foto.
        if len(item["author"]) > 120 or re.search(r"(?i)send me|social media|not in the public domain|specimen|legal action|ra ?boe", item["author"] + " " + item["file"]):
            continue
        if not item["free"] or item["mime"] not in ("image/jpeg", "image/png", "image/webp", "image/tiff"):
            continue
        if min(item["width"] or 0, item["height"] or 0) < 700:
            continue
        n = len(found) + 1
        dest = os.path.join(folder, f"{n:02d}.jpg")
        try:
            req = urllib.request.Request(item["thumb"], headers=UA)
            open(dest, "wb").write(urllib.request.urlopen(req, timeout=60).read())
        except Exception as e:
            print("anteprima non scaricata:", item["file"], e)
            continue
        found.append(item)
        print(f"{n:02d}  {item['license']:<14} {item['width']}x{item['height']}  {item['file']}")
        time.sleep(0.5)
    json.dump(found, open(os.path.join(folder, "candidati.json"), "w"), ensure_ascii=False, indent=1)


def info(filename, width=1600):
    data = get({"action": "query", "format": "json", "titles": "File:" + filename, "prop": "imageinfo",
                "iiprop": "url|extmetadata|size|mime|user", "iiurlwidth": width})
    page = next(iter(data["query"]["pages"].values()))
    return describe(page, width) if "imageinfo" in page else None


if __name__ == "__main__":
    if sys.argv[1] == "cerca":
        search(sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 16)
    elif sys.argv[1] == "categoria":
        search(sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 30, category=True)
    elif sys.argv[1] == "info":
        print(json.dumps(info(sys.argv[2]), ensure_ascii=False, indent=1))
