#!/usr/bin/env python3
"""Generates 10 high-detail 512x512 painted fish species UV textures (with scale patterns,
operculum shading & authentic species markings) plus upgraded water splash & post-swim water drip SFX."""
import math
import os
import random
import struct
import wave
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
TEX_DIR = ROOT / "assets" / "textures" / "aquarium"
AUDIO_DIR = ROOT / "assets" / "audio"
TEX_DIR.mkdir(parents=True, exist_ok=True)
AUDIO_DIR.mkdir(parents=True, exist_ok=True)


def clamp8(x: float) -> int:
    return max(0, min(255, int(round(x))))


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def smoothstep(e0: float, e1: float, x: float) -> float:
    if abs(e1 - e0) < 1e-6:
        return 1.0 if x >= e1 else 0.0
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def mix_rgb(c1, c2, t: float):
    t = max(0.0, min(1.0, t))
    return (
        lerp(c1[0], c2[0], t),
        lerp(c1[1], c2[1], t),
        lerp(c1[2], c2[2], t),
    )


def scale_shimmer(u: float, v: float, freq_u: float = 28.0, freq_v: float = 18.0) -> float:
    """Overlapping imbricated fish-scale relief & fin-ray striation."""
    if u > 0.74:
        # Fin rays radiating outward along the tail!
        ray = 0.5 + 0.5 * math.sin((v - 0.5) * 85.0 + (u - 0.74) * 14.0)
        return (ray - 0.5) * 0.16
    row = v * freq_v
    row_i = math.floor(row)
    fu = u * freq_u + (0.5 if (int(row_i) % 2 == 1) else 0.0)
    du = (fu - math.floor(fu)) - 0.5
    dv = (row - row_i) - 0.5
    d = math.sqrt(du * du + dv * dv * 1.25)
    rim = smoothstep(0.36, 0.50, d) - smoothstep(0.50, 0.62, d)
    core = 1.0 - smoothstep(0.0, 0.45, d)
    # Subtle gill operculum arc around u = 0.21
    gill_d = abs((u - 0.21) + ((v - 0.48) ** 2) * 0.38)
    gill = -0.22 * (1.0 - smoothstep(0.0, 0.016, gill_d)) * smoothstep(0.18, 0.28, v) * (1.0 - smoothstep(0.72, 0.82, v))
    return rim * 0.11 + core * 0.04 + gill


def generate_fish_texture(species_id: str, fn) -> None:
    W, H = 512, 512
    img = Image.new("RGBA", (W, H))
    px = img.load()
    for py in range(H):
        # Image y=0 is top (V_img=0 -> dorsal V=1.0 in standard UV after flip, wait: PIL y=0 is glTF V=0 or V=1?
        # In glTF/Godot, UV=(0,0) is TOP-LEFT of PNG image! Let's make v=1.0 dorsal (py=0) and v=0.0 belly (py=H-1),
        # and match that exact convention in Blender UV assignment (uv.y = 1.0 - v_dorsal? Wait: in Blender, UV (0,1) is TOP-LEFT of image, UV (0,0) is BOTTOM-LEFT!).
        # Yes! Blender glTF exporter maps Blender UV (u, 1) -> glTF UV (u, 0) -> PNG top row py=0!
        # So in PNG, py=0 corresponds to Blender uv.y = 1.0 (DORSAL TOP), and py=H-1 corresponds to Blender uv.y = 0.0 (VENTRAL BELLY)!
        v = 1.0 - (py / (H - 1.0))  # 0.0 = belly, 1.0 = dorsal back!
        for px_x in range(W):
            u = px_x / (W - 1.0)    # 0.0 = snout (-Z), 1.0 = tail tip (+Z)!
            r, g, b = fn(u, v)
            sh = scale_shimmer(u, v)
            # Gentle dorsal-to-ventral countershading highlight
            counter = (v - 0.5) * 14.0 + (1.0 - abs(v - 0.58) * 2.0) * 10.0
            r = r * (1.0 + sh) + counter
            g = g * (1.0 + sh) + counter
            b = b * (1.0 + sh) + counter
            px[px_x, py] = (clamp8(r), clamp8(g), clamp8(b), 255)
    img.save(TEX_DIR / f"fish_{species_id}.png")


def tex_clownfish(u: float, v: float):
    base = mix_rgb((252, 102, 18), (255, 138, 28), smoothstep(0.15, 0.75, v))
    # 3 curved white vertical bands w/ black trim!
    wiggle = math.sin(v * math.pi) * 0.032
    bands = [
        (0.24 + wiggle, 0.048),
        (0.49 - wiggle * 0.8, 0.056),
        (0.71 + wiggle * 0.5, 0.038),
    ]
    col = base
    for bc, bw in bands:
        d = abs(u - bc)
        black_m = 1.0 - smoothstep(bw, bw + 0.020, d)
        white_m = 1.0 - smoothstep(bw - 0.018, bw - 0.003, d)
        col = mix_rgb(col, (16, 14, 20), black_m)
        col = mix_rgb(col, (250, 250, 255), white_m)
    # Black margin on caudal & dorsal fin tips
    fin_tip = smoothstep(0.92, 0.98, u) + smoothstep(0.91, 0.97, v) * smoothstep(0.25, 0.72, u)
    col = mix_rgb(col, (18, 15, 22), min(1.0, fin_tip * 0.92))
    return col


def tex_blue_tang(u: float, v: float):
    col = mix_rgb((24, 92, 238), (38, 142, 255), 1.0 - abs(v - 0.45))
    # Iconic black surgeonfish palette loop from behind eye (u=0.22, v=0.68) to tail base (u=0.76)
    upper_arc = abs(v - (0.74 - 0.16 * math.sin(max(0.0, u - 0.18) * 4.2)))
    lower_loop = abs(v - (0.46 + 0.12 * math.cos((u - 0.56) * 7.0))) if 0.36 < u < 0.76 else 1.0
    in_palette = 0.0
    if 0.18 < u < 0.78:
        in_palette = max(1.0 - smoothstep(0.038, 0.058, upper_arc), 1.0 - smoothstep(0.032, 0.052, lower_loop))
        if u > 0.62 and 0.44 < v < 0.70:
            in_palette = max(in_palette, smoothstep(0.62, 0.68, u))
    col = mix_rgb(col, (14, 18, 34), in_palette)
    # Bright canary-yellow wedge caudal tail!
    yellow_tail = smoothstep(0.73, 0.79, u) * (1.0 - smoothstep(0.88, 0.96, abs(v - 0.5) * 2.0))
    col = mix_rgb(col, (255, 224, 34), yellow_tail)
    return col


def tex_golden_koi(u: float, v: float):
    # Pearl-ivory & metallic yamabuki gold base with organic Kohaku vermilion dorsal patches!
    col = mix_rgb((252, 244, 224), (255, 206, 74), smoothstep(0.25, 0.80, v))
    p1 = math.sin(u * 13.5 + 0.6) * math.cos((v - 0.65) * 7.5)
    p2 = math.sin(u * 23.0 - 1.4 + v * 5.0)
    patch = smoothstep(0.18, 0.32, p1 + 0.35 * p2) * smoothstep(0.28, 0.48, v) * (1.0 - smoothstep(0.75, 0.84, u))
    col = mix_rgb(col, (242, 74, 24), patch)
    # Crisp sumi ink accent spots
    sumi = smoothstep(0.74, 0.82, math.sin(u * 31.0 + 2.1) * math.sin(v * 19.0)) * smoothstep(0.45, 0.65, v) * (1.0 - smoothstep(0.74, 0.80, u))
    col = mix_rgb(col, (26, 22, 28), sumi * 0.85)
    return col


def tex_neon_tetra(u: float, v: float):
    # Olive-silver back, silver belly, brilliant ruby-red posterior belly, electric cyan lateral stripe!
    col = mix_rgb((218, 232, 245), (84, 118, 148), smoothstep(0.45, 0.92, v))
    red_band = smoothstep(0.38, 0.46, u) * (1.0 - smoothstep(0.76, 0.84, u)) * smoothstep(0.16, 0.26, v) * (1.0 - smoothstep(0.48, 0.56, v))
    col = mix_rgb(col, (248, 24, 58), red_band)
    stripe_center = 0.56 - 0.04 * u
    neon = (1.0 - smoothstep(0.045, 0.085, abs(v - stripe_center))) * smoothstep(0.06, 0.12, u) * (1.0 - smoothstep(0.72, 0.80, u))
    col = mix_rgb(col, (20, 248, 255), neon)
    # Translucent icy fins
    col = mix_rgb(col, (185, 242, 255), smoothstep(0.75, 0.84, u) * 0.65)
    return col


def tex_angelfish(u: float, v: float):
    col = mix_rgb((246, 240, 214), (236, 206, 132), smoothstep(0.35, 0.88, v))
    # 4 iconic vertical zebra bars curving gracefully back into dorsal/anal streamers
    curve = ((v - 0.5) ** 2) * 0.24
    for bc, bw in [(0.19, 0.026), (0.37 + curve, 0.034), (0.55 + curve * 1.2, 0.038), (0.72 + curve * 0.6, 0.026)]:
        bar = 1.0 - smoothstep(bw, bw + 0.022, abs(u - bc))
        col = mix_rgb(col, (22, 20, 28), bar * 0.92)
    return col


def tex_pufferfish(u: float, v: float):
    # Creamy white belly + sunny honey-yellow dorsal half with cute round chocolate spots!
    belly = 1.0 - smoothstep(0.38, 0.52, v)
    dorsal = mix_rgb((252, 210, 68), (228, 168, 42), smoothstep(0.55, 0.95, v))
    col = mix_rgb(dorsal, (252, 246, 232), belly)
    # Cute leopard/puffer spots on upper body
    gx = u * 16.0
    gy = v * 11.0
    dx = (gx - math.floor(gx)) - 0.5
    dy = (gy - math.floor(gy)) - 0.5
    spot = (1.0 - smoothstep(0.16, 0.25, math.sqrt(dx * dx + dy * dy))) * smoothstep(0.44, 0.56, v) * (1.0 - smoothstep(0.74, 0.80, u))
    col = mix_rgb(col, (82, 48, 22), spot * 0.88)
    return col


def tex_crimson_betta(u: float, v: float):
    # Velvety goth dark-plum head -> jewel crimson body -> ruffled hot-pink & obsidian-edged Halfmoon veil fins!
    body = mix_rgb((54, 16, 44), (218, 22, 74), smoothstep(0.18, 0.42, u))
    veil = mix_rgb((246, 32, 108), (255, 92, 168), 0.5 + 0.5 * math.sin((v - 0.5) * 46.0))
    col = mix_rgb(body, veil, smoothstep(0.56, 0.70, u))
    lace_edge = smoothstep(0.90, 0.97, u) + smoothstep(0.89, 0.96, v) * smoothstep(0.35, 0.80, u) + (1.0 - smoothstep(0.04, 0.11, v)) * smoothstep(0.35, 0.80, u)
    col = mix_rgb(col, (24, 10, 28), min(1.0, lace_edge * 0.85))
    return col


def tex_parrotfish(u: float, v: float):
    # Vivid emerald-turquoise scales with rose-coral scale borders & facial warpaint stripes!
    col = mix_rgb((26, 214, 168), (22, 158, 212), smoothstep(0.25, 0.80, v))
    rose_band = (1.0 - smoothstep(0.06, 0.14, abs(v - 0.66))) * smoothstep(0.15, 0.75, u)
    cheek = (1.0 - smoothstep(0.03, 0.06, abs(v - 0.44 - (u * 0.5)))) * (1.0 - smoothstep(0.20, 0.28, u))
    col = mix_rgb(col, (248, 86, 148), min(1.0, rose_band * 0.75 + cheek * 0.90))
    # Turquoise beak tip at snout (u < 0.07)
    col = mix_rgb(col, (110, 250, 232), 1.0 - smoothstep(0.04, 0.09, u))
    return col


def tex_goldfish(u: float, v: float):
    # Rich sunset-tangerine back -> warm pearl-white lower belly -> gossamer orange-tipped white fantail!
    col = mix_rgb((252, 244, 236), (255, 116, 20), smoothstep(0.26, 0.58, v))
    gossamer = mix_rgb((255, 142, 38), (255, 246, 240), smoothstep(0.74, 0.94, u))
    col = mix_rgb(col, gossamer, smoothstep(0.68, 0.78, u))
    return col


def tex_phantom_koi(u: float, v: float):
    # Cute-goth obsidian-velvet scales with glowing amethyst-violet & hot-pink celestial dorsal markings!
    col = mix_rgb((34, 24, 52), (18, 14, 30), smoothstep(0.2, 0.85, v))
    glow1 = smoothstep(0.16, 0.34, math.sin(u * 15.0 + 0.3) * math.cos((v - 0.68) * 6.5)) * smoothstep(0.38, 0.56, v)
    col = mix_rgb(col, (176, 88, 255), glow1 * (1.0 - smoothstep(0.74, 0.82, u)))
    pink_acc = smoothstep(0.58, 0.72, math.sin(u * 24.0 - 0.8) * math.sin(v * 12.0)) * smoothstep(0.48, 0.68, v)
    col = mix_rgb(col, (255, 58, 164), pink_acc * 0.85 * (1.0 - smoothstep(0.74, 0.82, u)))
    # Translucent violet-silver veil tail
    veil = mix_rgb((152, 104, 248), (235, 210, 255), smoothstep(0.74, 0.96, u))
    col = mix_rgb(col, veil, smoothstep(0.68, 0.78, u))
    return col


def write_wav(path: Path, samples, sr: int = 44100) -> None:
    with wave.open(str(path), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        buf = bytearray()
        for s in samples:
            v = max(-32767, min(32767, int(s * 32767.0)))
            buf.extend(struct.pack("<h", v))
        wf.writeframes(bytes(buf))


def generate_water_drip_and_splash_sfx() -> None:
    sr = 44100
    rng = random.Random(20261214)

    # 3 crisp upward-chirping spherical bubble/droplet plink water drips!
    drip_specs = [
        ("water_drip_0.wav", 620.0, 1480.0, 0.14),
        ("water_drip_1.wav", 760.0, 1740.0, 0.12),
        ("water_drip_2.wav", 520.0, 1260.0, 0.16),
    ]
    for fname, f0, f1, dur in drip_specs:
        n = int(sr * dur)
        samps = []
        phase = 0.0
        for i in range(n):
            t = i / sr
            u = min(1.0, t / 0.055)
            freq = f0 + (f1 - f0) * (u ** 1.8)
            phase += 2.0 * math.pi * freq / sr
            env = math.exp(-t * 28.0) * smoothstep(0.0, 0.004, t)
            # Tiny secondary droplet echo
            t2 = t - 0.065
            echo = 0.0
            if t2 > 0.0:
                echo = math.sin(2.0 * math.pi * (f1 * 1.18) * t2) * math.exp(-t2 * 45.0) * 0.24
            samps.append((math.sin(phase) * 0.55 + echo) * env)
        write_wav(AUDIO_DIR / fname, samps, sr)

    # Delightful, rich multi-stage plunge water splash ("water_splash_in.wav")!
    dur = 1.05
    n = int(sr * dur)
    samps = []
    lp1 = 0.0
    lp2 = 0.0
    bub_phases = [0.0] * 6
    bub_starts = [0.06, 0.13, 0.21, 0.30, 0.42, 0.56]
    bub_freqs = [290.0, 410.0, 520.0, 360.0, 640.0, 780.0]
    for i in range(n):
        t = i / sr
        wn = rng.uniform(-1.0, 1.0)
        # Initial deep cavity plunge thump (0..0.18s)
        thump = math.sin(2.0 * math.pi * (95.0 * math.exp(-t * 4.5)) * t) * math.exp(-t * 11.0) * 0.55
        # Band-filtered foamy water spray crest (peaks around 0.09s, decays smoothly)
        lp1 += (wn - lp1) * (0.28 if t < 0.25 else 0.14)
        lp2 += (lp1 - lp2) * 0.04
        band = lp1 - lp2
        spray_env = smoothstep(0.0, 0.035, t) * (0.65 * math.exp(-t * 4.2) + 0.35 * math.exp(-max(0.0, t - 0.16) * 5.0))
        # Joyful rising bubble-plink chorus!
        bubs = 0.0
        for bi in range(6):
            bt = t - bub_starts[bi]
            if 0.0 < bt < 0.14:
                bu = min(1.0, bt / 0.08)
                bf = bub_freqs[bi] * (1.0 + 0.95 * (bu ** 1.7))
                bub_phases[bi] += 2.0 * math.pi * bf / sr
                bubs += math.sin(bub_phases[bi]) * math.exp(-bt * 24.0) * 0.18
        val = (thump + band * spray_env * 0.95 + bubs) * 0.82
        samps.append(max(-0.98, min(0.98, val)))
    write_wav(AUDIO_DIR / "water_splash_in.wav", samps, sr)


def main() -> None:
    specs = [
        ("clownfish", tex_clownfish),
        ("blue_tang", tex_blue_tang),
        ("golden_koi", tex_golden_koi),
        ("neon_tetra", tex_neon_tetra),
        ("angelfish", tex_angelfish),
        ("pufferfish", tex_pufferfish),
        ("crimson_betta", tex_crimson_betta),
        ("parrotfish", tex_parrotfish),
        ("goldfish", tex_goldfish),
        ("phantom_koi", tex_phantom_koi),
    ]
    for sid, fn in specs:
        generate_fish_texture(sid, fn)
    generate_water_drip_and_splash_sfx()
    print(f"Generated 10 painted 512x512 fish textures in {TEX_DIR} and water drip/splash WAVs in {AUDIO_DIR}!")


if __name__ == "__main__":
    main()
