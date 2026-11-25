import json, re

with open("assets/data/qaloon_kfgqpc.json", "r", encoding="utf-8") as f:
    data = json.load(f)

def clean_len(txt):
    # Garde uniquement les lettres de base (sans diacritiques ni numéro final) pour mesurer la largeur visuelle
    t = re.sub(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0660-\u0669\u06F0-\u06F90-9\s\u00A0]', '', txt)
    return max(1, len(t))

by_page = {}
for item in data:
    p = int(str(item["page"]).split("-")[-1])
    by_page.setdefault(p, []).append(item)

result = {}

for p_num, ayahs in by_page.items():
    ayahs.sort(key=lambda x: (int(x["sura_no"]), int(x["aya_no"])))
    left_m = 0.130 if p_num in (1, 2) else 0.049
    right_m = 0.870 if p_num in (1, 2) else 0.950
    width = right_m - left_m

    # Estimer le poids de texte de chaque verset sur chacune de ses lignes
    line_segments = {l: list() for l in range(1, 16)}
    for a in ayahs:
        k = f"{a['sura_no']}:{a['aya_no']}"
        ls = max(1, min(15, int(a["line_start"])))
        le = max(ls, min(15, int(a["line_end"])))
        n_lines = le - ls + 1
        w_per_line = clean_len(a["aya_text"]) / n_lines
        for l in range(ls, le + 1):
            is_end = (l == le)
            line_segments.get(l).append((k, w_per_line, is_end))

    for l, segs in line_segments.items():
        if not segs:
            continue
        total_w = sum(s.__getitem__(1) for s in segs)
        acc_w = 0.0
        for idx, (k, seg_w, is_end) in enumerate(segs):
            acc_w += seg_w
            if is_end:
                if idx == len(segs) - 1:
                    rx = round(left_m + 0.015, 4)
                else:
                    ratio = acc_w / total_w
                    rx = round(right_m - ratio * width, 4)
                result.__setitem__(k, rx)

with open("assets/data/exact_rosettes.json", "w", encoding="utf-8") as f:
    json.dump(result, f, separators=(",", ":"))

print("OK :", len(result), "rosaces calculees mathematiquement ! Exemple p50 :", {k: result.get(k) for k in ["3:1", "3:2", "3:3", "3:4", "3:5"]})
