#!/usr/bin/env python3
"""Gera os mapas de textura do capítulo 1 (normal, sujeira e poça).
Tudo procedural e tileável: nenhum asset externo entra no build."""
import numpy as np
from PIL import Image
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "textures")
PADRAO = 0


def grade(rng, freq, size):
    """Ruído de valor periódico: grade aleatória interpolada com smoothstep."""
    g = rng.random((freq, freq)).astype(np.float32)
    ys = np.linspace(0, freq, size, endpoint=False)
    xs = np.linspace(0, freq, size, endpoint=False)
    y0 = np.floor(ys).astype(int) % freq
    x0 = np.floor(xs).astype(int) % freq
    y1 = (y0 + 1) % freq
    x1 = (x0 + 1) % freq
    fy = ys - np.floor(ys)
    fx = xs - np.floor(xs)
    fy = (fy * fy * (3 - 2 * fy)).astype(np.float32)
    fx = (fx * fx * (3 - 2 * fx)).astype(np.float32)
    a = g[np.ix_(y0, x0)]
    b = g[np.ix_(y0, x1)]
    c = g[np.ix_(y1, x0)]
    d = g[np.ix_(y1, x1)]
    top = a + (b - a) * fx[None, :]
    bot = c + (d - c) * fx[None, :]
    return top + (bot - top) * fy[:, None]


def fbm(seed, size, freq=4, octaves=5, gain=0.5):
    rng = np.random.default_rng(seed)
    total = np.zeros((size, size), np.float32)
    amp, f, norm = 1.0, freq, 0.0
    for _ in range(octaves):
        total += grade(rng, f, size) * amp
        norm += amp
        amp *= gain
        f *= 2
    return total / norm


def normal_map(height, strength=2.0):
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5
    nx, ny, nz = -dx * strength, -dy * strength, np.ones_like(height)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([nx / ln, ny / ln, nz / ln], axis=-1) * 0.5 + 0.5
    return (np.clip(rgb, 0, 1) * 255).astype(np.uint8)


def save(name, arr):
    Image.fromarray(arr).save(os.path.join(OUT, name), optimize=True)
    print(name, arr.shape)


S = 256

# asfalto: grão fino + remendo, relevo seco
h = fbm(11, S, freq=6, octaves=6) * 0.65 + fbm(12, S, freq=24, octaves=3) * 0.35
save("asphalt_normal.png", normal_map(h, 1.6))
dirt = np.clip(fbm(13, S, freq=3, octaves=4) * 1.6 - 0.55, 0, 1)
poça = np.clip((fbm(14, S, freq=2, octaves=4) - 0.52) * 3.0, 0, 1)
alfa = np.clip(dirt * 0.85 + poça * 0.5, 0, 1)
rgba = np.stack([dirt, dirt * 0.96, dirt * 0.9, alfa], axis=-1)
save("asphalt_dirt.png", (rgba * 255).astype(np.uint8))
save("puddle_mask.png", (poça * 255).astype(np.uint8))

# calçada: placa lisa com junta e mancha
h2 = fbm(21, S, freq=5, octaves=5) * 0.5 + fbm(22, S, freq=16, octaves=2) * 0.5
save("sidewalk_normal.png", normal_map(h2, 1.2))

# parede de concreto: reboco + junta de fôrma
h3 = fbm(31, S, freq=4, octaves=6) * 0.6 + fbm(32, S, freq=20, octaves=3) * 0.4
save("wall_normal.png", normal_map(h3, 2.2))

# fachada: tijolo/reboco em relevo mais forte + sujeira de calha
h4 = fbm(41, S, freq=8, octaves=6)
save("facade_normal.png", normal_map(h4, 2.8))
d2 = np.clip(fbm(42, S, freq=5, octaves=5) * 1.5 - 0.45, 0, 1)
rgba2 = np.stack([d2, d2 * 0.94, d2 * 0.86, np.clip(d2 * 1.1, 0, 1)], axis=-1)
save("facade_dirt.png", (rgba2 * 255).astype(np.uint8))
