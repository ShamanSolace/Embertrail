#!/usr/bin/env python3
"""Original square / triangle / noise jingles. Not transcriptions of any recording."""

import math
import random
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
SR = 22050


def clamp_mix(tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, s in enumerate(t):
            out[i] += s
    peak = max(1e-6, max(abs(s) for s in out))
    if peak > 0.98:
        out = [s / peak * 0.95 for s in out]
    return out


def write_wav(path, samples):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples)
        w.writeframes(frames)


def tone(kind, freq, dur, vol, slide=0.0):
    total = max(1, int(SR * dur))
    atk = max(1, int(SR * 0.012))
    rel = max(1, int(SR * 0.04))
    out = []
    phase = 0.0
    for i in range(total):
        t = i / SR
        f = freq + slide * t
        phase += f / SR
        frac = phase % 1.0
        if kind == "square":
            v = 1.0 if frac < 0.5 else -1.0
            # a little octave-down body so it isn't a buzzer
            v = v * 0.75 + (1.0 if (phase * 0.5) % 1.0 < 0.5 else -1.0) * 0.25
        elif kind == "triangle":
            v = 4.0 * abs(frac - 0.5) - 1.0
        else:
            v = random.uniform(-1, 1)
        g = 1.0
        if i < atk:
            g = i / atk
        if i > total - rel:
            g = max(0.0, (total - i) / rel)
        out.append(v * vol * g)
    return out


def place(buf, samples, at):
    start = int(at * SR)
    need = start + len(samples)
    if len(buf) < need:
        buf.extend([0.0] * (need - len(buf)))
    for i, s in enumerate(samples):
        buf[start + i] += s


def noise_hat(dur, vol):
    total = int(SR * dur)
    out = []
    for i in range(total):
        g = (1.0 - i / total) ** 2
        out.append(random.uniform(-1, 1) * vol * g)
    return out


def melody(notes, bpm, kind, vol, octave_shift=0):
    beat = 60.0 / bpm
    buf = []
    t = 0.0
    for midi, beats in notes:
        if midi is None:
            t += beats * beat
            continue
        freq = 440.0 * (2 ** ((midi + octave_shift - 69) / 12))
        place(buf, tone(kind, freq, beats * beat * 0.92, vol), t)
        t += beats * beat
    return buf


def bassline(notes, bpm, vol):
    return melody(notes, bpm, "triangle", vol)


def hats(length, bpm, vol, every=2):
    beat = 60.0 / bpm
    buf = []
    t = 0.0
    i = 0
    while t < length:
        if i % every == 1:
            place(buf, noise_hat(0.04, vol), t)
        t += beat
        i += 1
    return buf


def help_heal_fix():
    # Original. Slow, minor, a mending phrase that falls instead of resolving upward.
    # The Ab and E are the slightly wrong colors; the line still comes home to D.
    bpm = 84
    lead = [
        (62, 1), (65, 1), (67, 1), (65, 1),
        (62, 1), (60, 1), (62, 2),
        (65, 1), (67, 1), (70, 1), (69, 1),
        (67, 1), (65, 1), (62, 2),
        (62, 1), (65, 1), (68, 1), (67, 1),  # Ab
        (65, 1), (64, 1), (62, 2),  # E natural, then D
        (None, 2),
    ]
    lead = lead + lead
    bass = [
        (38, 4), (41, 4), (43, 4), (38, 4),
        (38, 4), (41, 4), (36, 4), (38, 4),
    ]
    a = melody(lead, bpm, "square", 0.22)
    b = bassline(bass, bpm, 0.16)
    h = hats(len(a) / SR, bpm, 0.05, every=2)
    return clamp_mix([a, b, h])


def a_name():
    # Original. Two syllables, said twice, then a small step that does not triumph.
    bpm = 96
    phrase = [
        (69, 1), (72, 1), (69, 1), (67, 1.5),
        (None, 0.5),
        (69, 1), (72, 1), (69, 1), (67, 2),
        (71, 1), (72, 1), (71, 1), (69, 1),
        (67, 1), (69, 2),
        (None, 1),
    ]
    lead = phrase + phrase
    bass = [(45, 4), (41, 4), (43, 4), (45, 4)] * 2
    a = melody(lead, bpm, "square", 0.22)
    b = bassline(bass, bpm, 0.15)
    h = hats(len(a) / SR, bpm, 0.04, every=2)
    return clamp_mix([a, b, h])


def a_name_twisted():
    # The same contour with a minor second rubbing under it. Archive, not synthwave.
    base = a_name()
    rub = tone("triangle", 440.0 * (2 ** ((68 - 69) / 12)), len(base) / SR, 0.05)
    return clamp_mix([base, rub])


def town_bed():
    # Almost silence under the canopy: a low triangle and a little fire-crackle.
    random.seed(3)
    dur = 8.0
    drone = tone("triangle", 73.4, dur, 0.06)  # D2
    crack = [0.0] * len(drone)
    t = 0.2
    while t < dur:
        place(crack, noise_hat(random.uniform(0.02, 0.06), random.uniform(0.02, 0.05)), t)
        t += random.uniform(0.25, 0.7)
    return clamp_mix([drone, crack])


def road_bed():
    bpm = 76
    # A walking ostinato, original, quiet. Not a song the party is singing.
    lead = [(62, 2), (None, 2), (65, 2), (None, 1), (64, 1), (62, 4)] * 2
    a = melody(lead, bpm, "square", 0.08)
    b = bassline([(38, 4), (36, 4)] * 4, bpm, 0.1)
    return clamp_mix([a, b])


def night_bed():
    # Two drones a minor second apart: beautiful, and one of them should not be there.
    dur = 10.0
    d = tone("triangle", 73.4, dur, 0.07)  # D2
    eb = tone("triangle", 77.8, dur, 0.045)  # Eb2, the wrong one
    random.seed(9)
    air = [0.0] * int(SR * dur)
    t = 0.0
    while t < dur:
        place(air, noise_hat(0.08, 0.015), t)
        t += 0.5
    return clamp_mix([d, eb, air])


def blip():
    return tone("square", 520, 0.06, 0.2)


def main():
    songs = {
        "help_heal_fix.wav": help_heal_fix(),
        "a_name.wav": a_name(),
        "a_name_twisted.wav": a_name_twisted(),
        "town_bed.wav": town_bed(),
        "road_bed.wav": road_bed(),
        "night_bed.wav": night_bed(),
        "blip.wav": blip(),
    }
    for name, data in songs.items():
        write_wav(OUT / name, data)
        print(name, round(len(data) / SR, 2), "s")


if __name__ == "__main__":
    main()
