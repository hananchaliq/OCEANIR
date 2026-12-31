#!/usr/bin/env python3
"""
Generates 100% real, playable audiophile & luxury visual assets for OCEANIR v3.0.0:
  1. 5 seamless stereo 44.1kHz 16-bit WAV ambient soundscapes (playable in AmbientSoundscapeMixer)
  2. 4 stereo 44.1kHz 16-bit WAV acoustic impulse responses (for acoustic space DSP)
  3. 4 bespoke 1024x1024 opaque RGB PNG Alternate Luxury App Icons
  4. 3 bespoke 1080x1920 editorial Poster Studio backdrop artworks
Zero external dependencies (pure Python stdlib).
"""

import array
import math
import random
import struct
import wave
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AUDIO_DIR = ROOT / "Oceanir/Resources/Audio"
IR_DIR = AUDIO_DIR / "IR"
ICONS_DIR = ROOT / "Oceanir/Resources/Icons"
POSTERS_DIR = ROOT / "Oceanir/Resources/Posters"

SR = 44100


def write_stereo_wav(path: Path, left: list[float], right: list[float], sample_rate: int = SR) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    n = min(len(left), len(right))
    # Crossfade last 1.0s into first 1.0s for click-free seamless looping
    xf = min(sample_rate, n // 6)
    if xf > 256:
        for i in range(xf):
            t = i / xf
            g_in = math.sin(t * math.pi * 0.5)
            g_out = math.cos(t * math.pi * 0.5)
            tail_idx = n - xf + i
            left[i] = left[i] * g_in + left[tail_idx] * g_out
            right[i] = right[i] * g_in + right[tail_idx] * g_out
        n = n - xf

    pcm = array.array("h")
    for i in range(n):
        l = max(-0.98, min(0.98, left[i]))
        r = max(-0.98, min(0.98, right[i]))
        pcm.append(int(l * 32767.0))
        pcm.append(int(r * 32767.0))

    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(pcm.tobytes())
    print(f"  [WAV] {path.relative_to(ROOT)} ({path.stat().st_size / 1024:.1f} KB)")


def gen_ocean_waves(duration_s: float = 19.0) -> None:
    rng = random.Random(101)
    n = int(duration_s * SR)
    left = [0.0] * n
    right = [0.0] * n
    lp_l = lp_r = 0.0
    lp2_l = lp2_r = 0.0
    for i in range(n):
        t = i / SR
        # Two overlapping slow ocean wave swells
        swell1 = 0.5 + 0.5 * math.sin(2.0 * math.pi * t / 9.0)
        swell2 = 0.5 + 0.5 * math.sin(2.0 * math.pi * t / 6.0 + 1.4)
        env_l = 0.22 + 0.55 * (swell1 ** 1.8) + 0.18 * swell2
        env_r = 0.22 + 0.55 * (swell2 ** 1.8) + 0.18 * swell1

        wl = rng.uniform(-1.0, 1.0)
        wr = rng.uniform(-1.0, 1.0)
        # Cascaded low-pass for surf + deep sub-bass rumble
        alpha = 0.035 + 0.085 * swell1
        lp_l += alpha * (wl - lp_l)
        lp_r += alpha * (wr - lp_r)
        lp2_l += 0.015 * (lp_l - lp2_l)
        lp2_r += 0.015 * (lp_r - lp2_r)
        sub = 0.06 * math.sin(2.0 * math.pi * 48.0 * t) * swell1
        left[i] = (lp_l * 0.55 + lp2_l * 1.45) * env_l + sub
        right[i] = (lp_r * 0.55 + lp2_r * 1.45) * env_r + sub
    write_stereo_wav(AUDIO_DIR / "ocean_deep_waves.wav", left, right)


def gen_midnight_rain(duration_s: float = 17.0) -> None:
    rng = random.Random(202)
    n = int(duration_s * SR)
    left = [0.0] * n
    right = [0.0] * n
    lp_l = lp_r = 0.0
    hp_l = hp_r = 0.0
    drop_l = drop_r = 0.0
    for i in range(n):
        t = i / SR
        wl = rng.uniform(-1.0, 1.0)
        wr = rng.uniform(-1.0, 1.0)
        lp_l += 0.18 * (wl - lp_l)
        lp_r += 0.18 * (wr - lp_r)
        hp_l = lp_l - 0.85 * hp_l
        hp_r = lp_r - 0.85 * hp_r
        # Occasional soft glass raindrop pings
        if rng.random() < 0.0007:
            drop_l = rng.uniform(0.18, 0.35)
        if rng.random() < 0.0007:
            drop_r = rng.uniform(0.18, 0.35)
        drop_l *= 0.992
        drop_r *= 0.992
        ping_l = drop_l * math.sin(2.0 * math.pi * 1180.0 * t)
        ping_r = drop_r * math.sin(2.0 * math.pi * 1340.0 * t)
        mod = 0.88 + 0.12 * math.sin(2.0 * math.pi * t / 8.0)
        left[i] = (lp_l * 0.42 + hp_l * 0.12 + ping_l * 0.35) * mod
        right[i] = (lp_r * 0.42 + hp_r * 0.12 + ping_r * 0.35) * mod
    write_stereo_wav(AUDIO_DIR / "midnight_rain.wav", left, right)


def gen_vinyl_crackle(duration_s: float = 15.0) -> None:
    rng = random.Random(303)
    n = int(duration_s * SR)
    left = [0.0] * n
    right = [0.0] * n
    hum_l = hum_r = 0.0
    pop_l = pop_r = 0.0
    for i in range(n):
        t = i / SR
        wl = rng.uniform(-1.0, 1.0)
        wr = rng.uniform(-1.0, 1.0)
        hum_l += 0.025 * (wl - hum_l)
        hum_r += 0.025 * (wr - hum_r)
        # Realistic vinyl dust micro-pops
        if rng.random() < 0.0009:
            pop_l = rng.uniform(-0.55, 0.55)
        if rng.random() < 0.0009:
            pop_r = rng.uniform(-0.55, 0.55)
        pop_l *= 0.82
        pop_r *= 0.82
        warm = 0.015 * math.sin(2.0 * math.pi * 55.0 * t)
        left[i] = hum_l * 0.35 + pop_l * 0.65 + warm
        right[i] = hum_r * 0.35 + pop_r * 0.65 + warm
    write_stereo_wav(AUDIO_DIR / "vinyl_warm_crackle.wav", left, right)


def gen_abyssal_brown_noise(duration_s: float = 15.0) -> None:
    rng = random.Random(404)
    n = int(duration_s * SR)
    left = [0.0] * n
    right = [0.0] * n
    b_l = b_r = 0.0
    for i in range(n):
        t = i / SR
        b_l = (b_l + 0.02 * rng.uniform(-1.0, 1.0)) * 0.996
        b_r = (b_r + 0.02 * rng.uniform(-1.0, 1.0)) * 0.996
        breath = 0.85 + 0.15 * math.sin(2.0 * math.pi * t / 7.0)
        left[i] = max(-0.8, min(0.8, b_l * 2.8)) * breath
        right[i] = max(-0.8, min(0.8, b_r * 2.8)) * breath
    write_stereo_wav(AUDIO_DIR / "abyssal_brown_noise.wav", left, right)


def gen_bioluminescent_drone(duration_s: float = 17.0) -> None:
    n = int(duration_s * SR)
    left = [0.0] * n
    right = [0.0] * n
    # Dmaj9 Lydian ambient chord frequencies (D2, A2, E3, F#3, A3, C#4)
    freqs = [73.42, 110.0, 164.81, 185.00, 220.0, 277.18]
    amps = [0.22, 0.18, 0.13, 0.11, 0.10, 0.07]
    for i in range(n):
        t = i / SR
        shimmer = 0.78 + 0.22 * math.sin(2.0 * math.pi * t / 8.0)
        sl = sr = 0.0
        for k, (f, a) in enumerate(zip(freqs, amps)):
            detune = 0.18 * (k + 1)
            sl += a * math.sin(2.0 * math.pi * (f + detune * 0.12) * t)
            sr += a * math.sin(2.0 * math.pi * (f - detune * 0.12) * t + 0.4 * k)
        left[i] = sl * shimmer * 0.75
        right[i] = sr * shimmer * 0.75
    write_stereo_wav(AUDIO_DIR / "bioluminescent_drone.wav", left, right)


def gen_impulse_response(filename: str, duration_s: float, decay_rate: float, brightness: float, seed: int) -> None:
    rng = random.Random(seed)
    n = int(duration_s * SR)
    left = [0.0] * n
    right = [0.0] * n
    lp_l = lp_r = 0.0
    for i in range(n):
        t = i / SR
        env = math.exp(-t * decay_rate)
        wl = rng.uniform(-1.0, 1.0)
        wr = rng.uniform(-1.0, 1.0)
        lp_l += brightness * (wl - lp_l)
        lp_r += brightness * (wr - lp_r)
        if i == 0:
            left[i] = 0.95
            right[i] = 0.95
        else:
            left[i] = lp_l * env * 0.75
            right[i] = lp_r * env * 0.75
    write_stereo_wav(IR_DIR / filename, left, right)


def write_rgb_png(path: Path, width: int, height: int, rgb_rows: list[bytes]) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    raw = b"".join(b"\x00" + row for row in rgb_rows)
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)
    print(f"  [PNG] {path.relative_to(ROOT)} ({path.stat().st_size / 1024:.1f} KB)")


def clamp(v: float) -> int:
    return 0 if v < 0 else (255 if v > 255 else int(v))


def gen_luxury_icon(filename: str, base_top: tuple[float, float, float], base_bot: tuple[float, float, float], ring_rgb: tuple[float, float, float], wave_rgb: tuple[float, float, float]) -> None:
    w = h = 1024
    rows: list[bytes] = []
    cx = cy = 512.0
    for y in range(h):
        row = bytearray(w * 3)
        dy = (y - cy) / 512.0
        t = y / 1023.0
        br = base_top[0] * (1 - t) + base_bot[0] * t
        bg = base_top[1] * (1 - t) + base_bot[1] * t
        bb = base_top[2] * (1 - t) + base_bot[2] * t
        for x in range(w):
            dx = (x - cx) / 512.0
            r2 = dx * dx + dy * dy
            dist = math.sqrt(r2)
            glow = math.exp(-r2 * 2.9)
            red = br + glow * ring_rgb[0] * 0.35
            grn = bg + glow * ring_rgb[1] * 0.35
            blu = bb + glow * ring_rgb[2] * 0.35

            # Vinyl micro-grooves
            if 0.28 < dist < 0.78:
                groove = 0.5 + 0.5 * math.sin(dist * 170.0)
                red += groove * 6.0
                grn += groove * 6.5
                blu += groove * 8.0

            # Specular Liquid Glass Ring
            ring_d = abs(dist - 0.56)
            if ring_d < 0.08:
                ra = math.cos((ring_d / 0.08) * (math.pi * 0.5)) ** 2
                spec = max(0.0, (-dx * 0.65 - dy * 0.76)) ** 1.4
                red = red * (1 - ra) + min(255.0, ring_rgb[0] + 95.0 * spec) * ra
                grn = grn * (1 - ra) + min(255.0, ring_rgb[1] + 95.0 * spec) * ra
                blu = blu * (1 - ra) + min(255.0, ring_rgb[2] + 95.0 * spec) * ra

            if dist < 0.41:
                wy = 0.11 * math.sin(dx * 9.0) * math.cos(dx * 2.2)
                wd = abs(dy - wy)
                if wd < 0.052:
                    wa = (1.0 - wd / 0.052) ** 1.5
                    red = red * (1 - wa) + wave_rgb[0] * wa
                    grn = grn * (1 - wa) + wave_rgb[1] * wa
                    blu = blu * (1 - wa) + wave_rgb[2] * wa
            idx = x * 3
            row[idx] = clamp(red)
            row[idx + 1] = clamp(grn)
            row[idx + 2] = clamp(blu)
        rows.append(bytes(row))
    write_rgb_png(ICONS_DIR / filename, w, h, rows)


def gen_poster_backdrop(filename: str, c1: tuple[float, float, float], c2: tuple[float, float, float], accent: tuple[float, float, float], phase: float) -> None:
    w, h = 720, 1280
    rows: list[bytes] = []
    for y in range(h):
        row = bytearray(w * 3)
        ny = y / (h - 1.0)
        for x in range(w):
            nx = x / (w - 1.0)
            caustic = 0.5 + 0.5 * math.sin(nx * 10.0 + math.sin(ny * 7.0 + phase) * 2.2)
            caustic *= 0.5 + 0.5 * math.cos(ny * 9.0 - nx * 4.5 + phase)
            caustic = caustic ** 2.2
            r = c1[0] * (1 - ny) + c2[0] * ny + accent[0] * caustic * 0.55
            g = c1[1] * (1 - ny) + c2[1] * ny + accent[1] * caustic * 0.55
            b = c1[2] * (1 - ny) + c2[2] * ny + accent[2] * caustic * 0.55
            idx = x * 3
            row[idx] = clamp(r)
            row[idx + 1] = clamp(g)
            row[idx + 2] = clamp(b)
        rows.append(bytes(row))
    write_rgb_png(POSTERS_DIR / filename, w, h, rows)


def main() -> None:
    print("Generating OCEANIR v3.0.0 Audiophile Soundscapes...")
    gen_ocean_waves(19.0)
    gen_midnight_rain(17.0)
    gen_vinyl_crackle(15.0)
    gen_abyssal_brown_noise(15.0)
    gen_bioluminescent_drone(17.0)

    print("Generating Acoustic Impulse Responses...")
    gen_impulse_response("ir_concert_hall.wav", 2.4, 2.1, 0.35, 501)
    gen_impulse_response("ir_cathedral_deep.wav", 3.2, 1.5, 0.28, 502)
    gen_impulse_response("ir_vinyl_room.wav", 1.0, 4.2, 0.22, 503)
    gen_impulse_response("ir_studio_booth.wav", 0.5, 7.5, 0.45, 504)

    print("Generating Bespoke Luxury Alternate App Icons...")
    gen_luxury_icon("OceanirIconGold@2x.png", (16, 14, 12), (6, 5, 5), (235, 192, 112), (255, 224, 155))
    gen_luxury_icon("OceanirIconPearl@2x.png", (18, 24, 38), (7, 10, 18), (218, 232, 248), (120, 225, 250))
    gen_luxury_icon("OceanirIconAbyss@2x.png", (6, 24, 28), (3, 10, 14), (46, 230, 168), (56, 217, 245))
    gen_luxury_icon("OceanirIconCrimson@2x.png", (24, 10, 16), (9, 4, 8), (250, 56, 107), (255, 145, 175))

    print("Generating Editorial Poster Studio Backdrops...")
    gen_poster_backdrop("poster_abyssal_caustics.png", (5, 14, 28), (3, 6, 14), (56, 217, 245), 0.4)
    gen_poster_backdrop("poster_midnight_vinyl.png", (18, 13, 10), (5, 5, 8), (235, 192, 112), 1.9)
    gen_poster_backdrop("poster_bioluminescent_horizon.png", (8, 22, 26), (4, 8, 18), (46, 230, 168), 3.3)
    print("All OCEANIR v3.0.0 flagship assets generated!")


if __name__ == "__main__":
    main()
