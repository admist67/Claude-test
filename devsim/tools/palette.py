#!/usr/bin/env python3
"""Palette -> materials and the recolored KayKit atlas.

Reads data/palette.json; writes assets/materials/<key>.tres (toon diffuse, no specular)
and the KayKit atlas recolored cell by cell (keeps part of the original gradient).
Run from devsim/: python3 tools/palette.py
"""

import json
import pathlib

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
PAL = json.loads((ROOT / "data/palette.json").read_text())
OUT = ROOT / "assets/materials"


def rgba(hex_str: str) -> list[float]:
    h = hex_str.lstrip("#")
    vals = [int(h[i : i + 2], 16) / 255.0 for i in range(0, len(h), 2)]
    return vals + [1.0] * (4 - len(vals))


def color(vals: list[float]) -> str:
    return "Color(%s)" % ", ".join("%.4g" % v for v in vals)


def write(key: str, props: dict, ext: str = "") -> None:
    head = '[gd_resource type="StandardMaterial3D" format=3]\n\n'
    if ext:
        steps = ext.count("[ext_resource") + 1
        head = f'[gd_resource type="StandardMaterial3D" load_steps={steps} format=3]\n\n' + ext + "\n"
    body = "".join(f"{k} = {v}\n" for k, v in props.items())
    (OUT / f"{key}.tres").write_text(head + f'[resource]\nresource_name = "{key}"\n' + body)


def toon(extra: dict | None = None) -> dict:
    p = {"diffuse_mode": 3, "specular_mode": 2} if PAL["material"]["toon"] else {}
    p.update(extra or {})
    p["roughness"] = PAL["material"]["roughness"]
    return p


def materials() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for key, hex_str in PAL["colors"].items():
        write(key, toon({"albedo_color": color(rgba(hex_str))}))
    for key, e in PAL["emissive"].items():
        c = rgba(e["color"])
        if e.get("unshaded"):
            hdr = [v * e["energy"] for v in c[:3]] + [1.0]
            write(key, {"shading_mode": 0, "albedo_color": color(hdr)})
        else:
            write(key, toon({
                "albedo_color": color(c),
                "emission_enabled": "true",
                "emission": color(rgba(e["emission"])),
                "emission_energy_multiplier": e["energy"],
            }))
    write("glass", {
        "transparency": 1,
        "cull_mode": 2,
        "specular_mode": 2,
        "albedo_color": color(rgba(PAL["glass"])),
        "roughness": 0.05,
    })
    ka = PAL["kaykit_atlas"]
    ext = f'[ext_resource type="Texture2D" path="res://{ka["out"]}" id="1_atlas"]\n'
    write("kaykit_atlas", toon({"albedo_texture": 'ExtResource("1_atlas")'}), ext)
    g = ka["glow"]
    ext += f'[ext_resource type="Texture2D" path="res://{g["out"]}" id="2_glow"]\n'
    write("kaykit_glow", toon({
        "albedo_texture": 'ExtResource("1_atlas")',
        "emission_enabled": "true",
        "emission": color(rgba(g["emission"])),
        "emission_energy_multiplier": g["energy"],
        "emission_texture": 'ExtResource("2_glow")',
    }), ext)


def atlas() -> None:
    ka = PAL["kaykit_atlas"]
    src = np.asarray(Image.open(ROOT / ka["source"]).convert("RGB"), dtype=np.float32) / 255.0
    out = src.copy()
    lum = src @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    k = float(ka["gradient"])
    lo, hi = np.array(rgba(PAL["colors"]["metal_dark"])[:3]), np.array(rgba(PAL["colors"]["white"])[:3])
    for x, y, w, h, key in ka["cells"]:
        cell = lum[y : y + h, x : x + w]
        if key == "ramp":  # grey ramps -> indigo-tinted ramps
            out[y : y + h, x : x + w] = lo + (hi - lo) * cell[..., None]
            continue
        base = np.array(rgba(PAL["colors"][key])[:3])
        f = 1.0 + (cell / max(float(cell.mean()), 1e-3) - 1.0) * k
        out[y : y + h, x : x + w] = np.clip(base * f[..., None], 0.0, 1.0)
    Image.fromarray((out * 255.0 + 0.5).astype(np.uint8)).save(ROOT / ka["out"])
    mask = np.zeros(src.shape[:2], dtype=np.uint8)
    for x, y, w, h in ka["glow"]["rects"]:
        mask[y : y + h, x : x + w] = 255
    Image.fromarray(mask).convert("RGB").save(ROOT / ka["glow"]["out"])


if __name__ == "__main__":
    materials()
    atlas()
    print("palette:", len(list(OUT.glob("*.tres"))), "materials,", PAL["kaykit_atlas"]["out"])
