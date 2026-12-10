#!/usr/bin/env python3
"""Procedural 8-bit arcade audio generator for VwV.

Writes mono 16-bit PCM .wav files into assets/audio/ using only the Python
standard library, so the whole soundtrack is reproducible with:

    python tools/generate_audio.py

Run Godot once afterwards (`godot --headless --import`) so the files get
imported as AudioStreamWAV resources.
"""

import math
import os
import random
import struct
import wave

SR = 22050
HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(os.path.dirname(HERE), "assets", "audio")

random.seed(1337)


# ----------------------------------------------------------------------------
# Oscillators
# ----------------------------------------------------------------------------

def _sq(phase, duty=0.5):
    return 1.0 if (phase % 1.0) < duty else -1.0


def _saw(phase):
    return 2.0 * (phase % 1.0) - 1.0


def _tri(phase):
    p = phase % 1.0
    return 4.0 * p - 1.0 if p < 0.5 else 3.0 - 4.0 * p


def _sin(phase):
    return math.sin(2.0 * math.pi * phase)


_WAVES = {"square": _sq, "saw": _saw, "tri": _tri, "sine": _sin}


def osc(freq, dur, kind="square", vol=0.3, duty=0.5, attack=0.004,
        release=0.02, sweep=None, vibrato=0.0):
    """Tone with linear attack/release; exponential sweep to `sweep` Hz."""
    n = max(1, int(dur * SR))
    fn = _WAVES[kind]
    out = [0.0] * n
    phase = 0.0
    atk = max(1.0, attack * SR)
    rel = max(1.0, release * SR)
    for i in range(n):
        p = i / n
        f = freq if sweep is None else freq * (sweep / freq) ** p
        if vibrato:
            f *= 1.0 + vibrato * math.sin(2.0 * math.pi * 6.5 * (i / SR))
        phase += f / SR
        s = fn(phase, duty) if kind == "square" else fn(phase)
        env = min(1.0, i / atk) * min(1.0, (n - i) / rel)
        out[i] = s * vol * env
    return out


def noise(dur, vol=0.4, decay=6.0, smooth=0.4, attack=0.001):
    """Filtered noise burst; `smooth` 1.0 = white, lower = darker."""
    n = max(1, int(dur * SR))
    out = [0.0] * n
    y = 0.0
    atk = max(1.0, attack * SR)
    for i in range(n):
        y += smooth * (random.uniform(-1.0, 1.0) - y)
        env = math.exp(-decay * (i / n)) * min(1.0, i / atk)
        out[i] = y * vol * env
    return out


# ----------------------------------------------------------------------------
# Buffer helpers
# ----------------------------------------------------------------------------

def silence(dur):
    return [0.0] * max(1, int(dur * SR))


def mix(*layers):
    """Mix (offset_seconds, buffer) layers into one buffer."""
    end = 0.0
    for off, buf in layers:
        end = max(end, off + len(buf) / SR)
    out = [0.0] * max(1, int(end * SR))
    for off, buf in layers:
        start = int(off * SR)
        for i, v in enumerate(buf):
            j = start + i
            if j >= len(out):
                break
            out[j] += v
    return out


def seq(*notes):
    """Concatenate (buffer, gap_seconds) pairs sequentially."""
    out = []
    for buf, gap in notes:
        out.extend(buf)
        out.extend(silence(gap))
    return out


def gain(buf, factor):
    return [v * factor for v in buf]


def normalize(buf, peak=0.9):
    m = max(1e-9, max(abs(v) for v in buf))
    if m <= peak:
        return buf
    return [v * (peak / m) for v in buf]


def write_wav(name, buf):
    os.makedirs(OUT_DIR, exist_ok=True)
    buf = normalize(buf)
    path = os.path.join(OUT_DIR, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, v)) * 32767)) for v in buf
        ))
    print("wrote %-22s %5.2fs" % (name, len(buf) / SR))


# ----------------------------------------------------------------------------
# SFX
# ----------------------------------------------------------------------------

def sfx_shoot_smg():
    return mix(
        (0.0, osc(1400.0, 0.055, "square", 0.30, 0.35, sweep=420.0)),
        (0.0, noise(0.045, 0.10, 40.0, 0.75)),
    )


def sfx_shoot_rifle():
    return mix(
        (0.0, osc(520.0, 0.13, "square", 0.34, 0.5, sweep=90.0)),
        (0.0, noise(0.12, 0.16, 22.0, 0.55)),
        (0.01, osc(140.0, 0.14, "tri", 0.20, sweep=60.0)),
    )


def sfx_shoot_mg():
    return mix(
        (0.0, osc(1900.0, 0.06, "square", 0.26, 0.25, sweep=700.0)),
        (0.0, noise(0.06, 0.14, 34.0, 0.9)),
    )


def sfx_jump():
    return osc(320.0, 0.16, "square", 0.28, 0.3, sweep=900.0, release=0.03)


def sfx_hurt():
    return mix(
        (0.0, osc(360.0, 0.30, "square", 0.34, 0.5, sweep=90.0, vibrato=0.03)),
        (0.0, noise(0.20, 0.10, 12.0, 0.3)),
    )


def sfx_explosion():
    return mix(
        (0.0, noise(0.55, 0.55, 7.0, 0.12)),
        (0.0, osc(120.0, 0.45, "sine", 0.55, sweep=40.0)),
        (0.02, noise(0.25, 0.30, 16.0, 0.5)),
    )


def sfx_enemy_die():
    return mix(
        (0.0, noise(0.22, 0.35, 13.0, 0.35)),
        (0.0, osc(220.0, 0.20, "square", 0.18, 0.5, sweep=55.0)),
    )


def sfx_pickup():
    return seq(
        (osc(660.0, 0.07, "square", 0.26, 0.25), 0.02),
        (osc(880.0, 0.07, "square", 0.26, 0.25), 0.02),
        (osc(1320.0, 0.16, "square", 0.24, 0.5), 0.0),
    )


def sfx_boss_roar():
    return mix(
        (0.0, osc(70.0, 0.85, "saw", 0.40, sweep=38.0, attack=0.05, release=0.25)),
        (0.0, noise(0.85, 0.20, 3.0, 0.10, attack=0.05)),
        (0.12, osc(105.0, 0.60, "square", 0.16, 0.5, sweep=52.0, vibrato=0.02)),
    )


def sfx_victory():
    notes = [523.25, 659.25, 783.99, 1046.50]
    layers = []
    t = 0.0
    for n in notes:
        layers.append((t, osc(n, 0.16, "square", 0.26, 0.3)))
        layers.append((t, osc(n / 2, 0.16, "tri", 0.14)))
        t += 0.13
    layers.append((t, osc(notes[-1], 0.55, "square", 0.28, 0.5, release=0.25)))
    layers.append((t, osc(notes[-1] / 2, 0.55, "tri", 0.16, release=0.25)))
    return mix(*layers)


def sfx_gameover():
    notes = [392.0, 311.13, 261.63, 196.0]
    layers = []
    t = 0.0
    for n in notes:
        layers.append((t, osc(n, 0.24, "square", 0.24, 0.5)))
        layers.append((t, osc(n / 2, 0.24, "tri", 0.14)))
        t += 0.20
    layers.append((t, osc(196.0, 0.7, "square", 0.22, 0.5, release=0.4, vibrato=0.02)))
    return mix(*layers)


# ----------------------------------------------------------------------------
# Stage music (8-bar loop, 140 BPM, A minor)
# ----------------------------------------------------------------------------

def build_music():
    bpm = 140.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    bars = 8
    total = bar * bars

    bass_roots = {"A": 55.0, "F": 43.65, "C": 65.41, "G": 49.0}
    chords = {
        "A": [220.0, 261.63, 329.63],
        "F": [174.61, 220.0, 261.63],
        "C": [261.63, 329.63, 392.0],
        "G": [196.0, 246.94, 293.66],
    }
    progression = ["A", "F", "C", "G"]

    layers = []
    for b in range(bars):
        name = progression[b % len(progression)]
        t0 = b * bar

        # Bass: driving 8th notes
        for k in range(8):
            layers.append((
                t0 + k * beat * 0.5,
                osc(bass_roots[name], beat * 0.46, "square", 0.13, 0.5,
                    attack=0.003, release=0.02),
            ))

        # Lead: 16th-note arpeggio on the off-8ths
        arp = chords[name] + [chords[name][1] * 2.0]
        for k in range(8):
            if k == 7:
                continue
            f = arp[k % len(arp)]
            layers.append((
                t0 + k * beat * 0.5 + beat * 0.25,
                osc(f, beat * 0.28, "square", 0.075, 0.25,
                    attack=0.002, release=0.02),
            ))

        # Kick
        for k in (0, 2):
            layers.append((
                t0 + k * beat,
                osc(110.0, 0.10, "sine", 0.45, attack=0.001, release=0.01,
                    sweep=42.0),
            ))

        # Snare
        for k in (1, 3):
            layers.append((t0 + k * beat, noise(0.12, 0.11, 14.0, 0.55)))

        # Hats
        for k in range(8):
            layers.append((t0 + k * beat * 0.5 + beat * 0.25,
                           noise(0.025, 0.05, 60.0, 0.95, attack=0.0005)))

    loop = mix(*layers)
    # Trim/pad to the exact bar count so the loop point is musical.
    want = int(total * SR)
    if len(loop) < want:
        loop += [0.0] * (want - len(loop))
    else:
        loop = loop[:want]
    # 2 ms declick ramps at the loop seam.
    ramp = int(0.002 * SR)
    for i in range(ramp):
        g = i / ramp
        loop[i] *= g
        loop[-1 - i] *= g
    return loop


# ----------------------------------------------------------------------------

def main():
    write_wav("shoot_smg.wav", sfx_shoot_smg())
    write_wav("shoot_rifle.wav", sfx_shoot_rifle())
    write_wav("shoot_mg.wav", sfx_shoot_mg())
    write_wav("jump.wav", sfx_jump())
    write_wav("hurt.wav", sfx_hurt())
    write_wav("explosion.wav", sfx_explosion())
    write_wav("enemy_die.wav", sfx_enemy_die())
    write_wav("pickup.wav", sfx_pickup())
    write_wav("boss_roar.wav", sfx_boss_roar())
    write_wav("victory.wav", sfx_victory())
    write_wav("gameover.wav", sfx_gameover())
    write_wav("music_stage.wav", build_music())


if __name__ == "__main__":
    main()
