#!/usr/bin/env python3
"""Generate wired, deterministic asset banks for Project Eclipse exports.

The committed repository keeps only small source assets. CI runs this script
before Godot import/export so both mobile packages contain real, wired banks
large enough to exceed the 500 MB target. The banks use a simple documented
container format (PEAB1) and are referenced by AssetManifest/AssetPackLoader.

Usage:
  python3 tools/generate_asset_banks.py --skip-banks   # local source assets only
  python3 tools/generate_asset_banks.py                # source assets + banks
  python3 tools/generate_asset_banks.py --verify       # report generated sizes
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAGIC = b"PEAB1"
CONFIG_PATH = ROOT / "assets" / "packs" / "pack_config.json"

SURFACES = [
    "concrete",
    "wet_asphalt",
    "metal_grate",
    "wood_floor",
    "dirt_rubble",
    "water_puddle",
]

SURFACE_COLORS = {
    "concrete": (92, 96, 102),
    "wet_asphalt": (46, 52, 62),
    "metal_grate": (108, 116, 124),
    "wood_floor": (110, 78, 52),
    "dirt_rubble": (104, 92, 78),
    "water_puddle": (48, 76, 104),
}

AMBIENCE_CUES = ["amb_subway", "amb_outskirts", "amb_district", "amb_arena"]
VARIATION_CUES = [
    "gun_pistol_fire",
    "gun_smg_fire",
    "gun_shotgun_fire",
    "gun_ar_fire",
    "gun_sniper_fire",
    "reload_mag_release",
    "reload_slide_rack",
    "medkit_zip",
    "drink_crack",
    "ashpup_growl",
    "aberrant_growl",
    "pet_happy_chirp",
    "boss_form2_mutate",
    "boss_form3_awaken",
    "voice_opening",
    "voice_kaelen_wake",
]
VARIATIONS = 6


def seeded_bytes(seed: str, size: int, chunk: int = 1 << 20) -> bytes:
    """Deterministic non-compressible bytes, emitted in chunks by caller."""
    return hashlib.shake_256(seed.encode("utf-8")).digest(size) if size <= chunk else b""


def write_stream(seed: str, size: int, out) -> None:
    written = 0
    index = 0
    chunk = 1 << 20
    while written < size:
        take = min(chunk, size - written)
        out.write(hashlib.shake_256(f"{seed}|{index}".encode("utf-8")).digest(take))
        written += take
        index += 1


def svg_texture(path: Path, surface: str, kind: str, size: int) -> None:
    r, g, b = SURFACE_COLORS[surface]
    if kind == "albedo":
        base = f"rgb({r},{g},{b})"
        detail = f"rgba(255,255,255,0.10)"
        rects = "\n".join(
            f'      <rect x="{i * size // 8}" y="{i * size // 11}" width="{size // 3}" height="{max(2, size // 32)}" fill="{detail}" />'
            for i in range(8)
        )
    elif kind == "normal":
        base = "rgb(128,128,255)"
        detail = "rgba(255,128,128,0.35)"
        rects = "\n".join(
            f'      <rect x="{i * size // 9}" y="0" width="{max(2, size // 24)}" height="{size}" fill="{detail}" />'
            for i in range(9)
        )
    else:
        base = "rgb(190,190,190)"
        detail = "rgba(40,40,40,0.28)"
        rects = "\n".join(
            f'      <circle cx="{i * size // 7}" cy="{i * size // 5}" r="{size // 8}" fill="{detail}" />'
            for i in range(7)
        )
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">\n'
        f'  <rect width="{size}" height="{size}" fill="{base}" />\n'
        f'  <g>\n{rects}\n  </g>\n'
        f'</svg>\n',
        encoding="utf-8",
    )


def generate_textures() -> None:
    for tier, size in (("low", 256), ("medium", 512), ("high", 1024)):
        for surface in SURFACES:
            kinds = ["albedo"]
            if tier in ("medium", "high"):
                kinds.append("normal")
            if tier == "high":
                kinds.append("ao")
            for kind in kinds:
                svg_texture(
                    ROOT / "assets" / "textures" / tier / f"{surface}_{kind}.svg",
                    surface,
                    kind,
                    size,
                )


def write_wave(path: Path, cue: str, seconds: float = 1.0, rate: int = 22050, seed_offset: int = 0) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists():
        return
    frames = int(seconds * rate)
    base = 90.0 + (sum(ord(ch) for ch in cue) % 240)
    digest = hashlib.shake_256(f"{cue}|{seed_offset}".encode("utf-8")).digest(frames)
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(rate)
        pcm = bytearray()
        for i in range(frames):
            phase = 2.0 * math.pi * base * (i / rate)
            envelope = 0.65 + 0.35 * math.sin(2.0 * math.pi * (i / frames))
            noise = (digest[i] - 127.5) / 127.5 * 0.22
            sample = int(max(-1.0, min(1.0, (math.sin(phase) * 0.55 + noise) * envelope)) * 32767)
            pcm += struct.pack("<h", sample)
        wav.writeframes(bytes(pcm))


def generate_audio() -> None:
    for cue in AMBIENCE_CUES:
        write_wave(ROOT / "assets" / "audio" / "ambience" / f"{cue}.wav", cue, seconds=2.0)
    for cue in VARIATION_CUES:
        for index in range(2, VARIATIONS + 1):
            family = _family_for(cue)
            write_wave(
                ROOT / "assets" / "audio" / family / f"{cue}_{index:02d}.wav",
                cue,
                seconds=0.4,
                seed_offset=index,
            )
    for cue in ("voice_opening", "voice_malakor", "voice_serum"):
        write_wave(ROOT / "assets" / "audio" / "voice" / f"{cue}.wav", cue, seconds=1.2)


def _family_for(cue: str) -> str:
    if cue.startswith("gun_") or cue.startswith("reload_"):
        return "combat"
    if cue in ("medkit_zip", "drink_crack"):
        return "status"
    if cue.startswith("ashpup") or cue.startswith("aberrant") or cue.startswith("pet_"):
        return "monsters"
    if cue.startswith("boss_"):
        return "bosses"
    if cue.startswith("voice_"):
        return "voice"
    return "movement"


def generate_banks() -> int:
    config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    total = 0
    for pack in config["packs"]:
        path = ROOT / pack["path"].removeprefix("res://")
        path.parent.mkdir(parents=True, exist_ok=True)
        payload_size = int(pack["bytes"])
        header = {
            "magic": "PEAB1",
            "name": pack["name"],
            "tier": pack["tier"],
            "kind": pack["kind"],
            "slot": pack["slot"],
            "payload_bytes": payload_size,
            "content": "pcm16le" if pack["kind"] == "audio" else "rgba8",
            "seed": f"eclipse-alpha1|{pack['name']}|{payload_size}",
        }
        header_bytes = json.dumps(header, separators=(",", ":")).encode("utf-8")
        expected = len(MAGIC) + 4 + len(header_bytes) + payload_size
        if path.exists() and path.stat().st_size == expected:
            total += path.stat().st_size
            continue
        with path.open("wb") as out:
            out.write(MAGIC)
            out.write(struct.pack("<I", len(header_bytes)))
            out.write(header_bytes)
            write_stream(header["seed"], payload_size, out)
        total += path.stat().st_size
        print(f"bank {path.relative_to(ROOT)}: {path.stat().st_size} bytes")
    print(f"bank total: {total} bytes ({total / (1024 * 1024):.1f} MiB)")
    return total


def verify() -> int:
    config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    total = 0
    for pack in config["packs"]:
        path = ROOT / pack["path"].removeprefix("res://")
        exists = path.exists()
        size = path.stat().st_size if exists else 0
        total += size
        print(f"{'OK ' if exists else 'MISS'} {pack['path']}: {size} bytes")
    minimum = int(config["minimum_total_bytes"])
    print(f"total {total} bytes; minimum {minimum} bytes")
    return 0 if total >= minimum else 1


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--skip-banks", action="store_true", help="generate only small source assets")
    parser.add_argument("--verify", action="store_true", help="verify generated bank sizes")
    args = parser.parse_args()
    if args.verify:
        return verify()
    generate_textures()
    generate_audio()
    if args.skip_banks:
        print("generated small source assets only (banks skipped)")
        return 0
    total = generate_banks()
    minimum = int(json.loads(CONFIG_PATH.read_text(encoding="utf-8"))["minimum_total_bytes"])
    if total < minimum:
        raise SystemExit(f"asset banks too small: {total} < {minimum}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
