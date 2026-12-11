#!/usr/bin/env python3
"""Gera a voz do capítulo 1 com o Piper 1.3 (offline, pt-BR).

Vozes aprovadas pelo autor: Cláudio=faber, Leo=jeff, Espinela=cadu.
As demais falas (Cleide, Sovereign, o chefe) usam uma dessas três com ritmo
próprio, porque o Piper não tem voz feminina pt-BR.

Saída: audio/voz/<quem>_<hash>.ogg + data/voice.json ("QUEM|texto" -> arquivo).
Rodar: /tmp/venv/bin/python tools/gen_voice.py [--start N] [--count N] [--sample]
"""
import argparse
import hashlib
import json
import os
import wave

import numpy as np
import soundfile as sf
from piper import PiperVoice, SynthesisConfig

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VOICE_DIR = "/tmp/voices"
OUT_DIR = os.path.join(ROOT, "audio", "voz")
OUT_MAP = os.path.join(ROOT, "data", "voice.json")
SAMPLE_DIR = os.path.join(ROOT, "art", "voz_teste")

# quem -> (modelo, length_scale, pausa máxima entre trechos)
VOICES = {
    "CLÁUDIO": ("faber", 1.00, None),
    "LEO": ("jeff", 1.00, None),
    "ESPINELA": ("cadu", 0.88, 0.055),
    "CLEIDE": ("cadu", 1.04, 0.12),
    "SOVEREIGN": ("faber", 0.96, 0.10),
    "O HOMEM": ("cadu", 0.90, 0.09),
    "SARN": ("cadu", 0.90, 0.09),
    "VAVÁ": ("jeff", 1.04, 0.12),
}

SAMPLES = [
    ("ESPINELA", "Sexta, dois mil e novecentos: tabela nova se atrasar, bom fim de semana.",
     "espinela_tabela_v2.ogg", 0.88, 0.05),
]


def tighten(x, sr, max_gap, thresh=0.012):
    """Corta pausas longas: deixa no máximo `max_gap` s de silêncio por trecho."""
    if max_gap is None:
        return x
    win = max(1, int(sr * 0.01))
    n = len(x) // win
    if n < 4:
        return x
    rms = np.sqrt((x[: n * win].reshape(n, win) ** 2).mean(1))
    sil = rms < thresh
    keep = np.ones(n, bool)
    allowed = max(1, int(max_gap * sr) // win)
    i = 0
    while i < n:
        if sil[i]:
            j = i
            while j < n and sil[j]:
                j += 1
            if (j - i) > allowed:
                keep[i + allowed: j] = False
            i = j
        else:
            i += 1
    if keep.all():
        return x
    y = x[: n * win][np.repeat(keep, win)]
    return np.concatenate([y, x[n * win:]])


def trim(x, sr, head=0.06, tail=0.08):
    win = max(1, int(sr * 0.01))
    n = len(x) // win
    if n < 4:
        return x
    rms = np.sqrt((x[: n * win].reshape(n, win) ** 2).mean(1))
    loud = np.where(rms >= 0.012)[0]
    if len(loud) == 0:
        return x
    a = max(0, int(loud[0] * win - head * sr))
    b = min(len(x), int((loud[-1] + 1) * win + tail * sr))
    return x[a:b]


def collect_lines():
    """Todas as falas de diálogo do capítulo, na ordem dos arquivos."""
    out = []
    with open(os.path.join(ROOT, "data", "claudio_lines.json"), encoding="utf-8") as f:
        claudio = json.load(f)
    for ctx in claudio:
        for line in claudio[ctx]:
            out.append(("CLÁUDIO", str(line)))
    with open(os.path.join(ROOT, "data", "cutscenes.json"), encoding="utf-8") as f:
        scenes = json.load(f)
    for scene_id in scenes:
        for shot in scenes[scene_id].get("shots", []):
            for cue in shot.get("cues", []):
                say = cue.get("say")
                if isinstance(say, list) and len(say) >= 2:
                    out.append((str(say[0]), str(say[1])))
    # M05: a cobrança do Espinela na porta (o texto do roteiro)
    out.append(("ESPINELA", "Pagou adiantado. Anotado. Isso te dá crédito, garoto — e crédito é a única coisa que eu vendo."))
    # tira repetidas mantendo a ordem
    seen, uniq = set(), []
    for who, text in out:
        k = (who, text.strip())
        if k in seen:
            continue
        seen.add(k)
        uniq.append((who, text))
    return uniq


def model_for(name):
    path = os.path.join(VOICE_DIR, f"pt_BR-{name}-medium.onnx")
    if not os.path.exists(path):
        raise SystemExit("modelo ausente: " + path)
    return PiperVoice.load(path)


def speak(voice, text, length_scale, silence, max_gap):
    cfg = SynthesisConfig(length_scale=length_scale, sentence_silence=silence)
    tmp = "/tmp/_voz_tmp.wav"
    with wave.open(tmp, "wb") as wf:
        voice.synthesize_wav(text, wf, syn_config=cfg)
    x, sr = sf.read(tmp, dtype="float32")
    if x.ndim > 1:
        x = x.mean(axis=1)
    x = tighten(x, sr, max_gap)
    x = trim(x, sr)
    return x, sr


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--start", type=int, default=0)
    ap.add_argument("--count", type=int, default=0)
    ap.add_argument("--sample", action="store_true")
    ap.add_argument("--missing", action="store_true")
    args = ap.parse_args()

    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(SAMPLE_DIR, exist_ok=True)

    if args.sample:
        for who, text, fname, ls, sil in SAMPLES:
            model, _, _ = VOICES[who]
            x, sr = speak(model_for(model), text, ls, sil, 0.055)
            sf.write(os.path.join(SAMPLE_DIR, fname), x, sr, format="OGG", subtype="VORBIS")
            print(f"{fname}: {len(x)/sr:.2f}s")
        return

    lines = collect_lines()
    if args.count:
        lines = lines[args.start: args.start + args.count]
    mapping = {}
    if os.path.exists(OUT_MAP) and (args.start or args.count or args.missing):
        with open(OUT_MAP, encoding="utf-8") as f:
            mapping = json.load(f)

    voices = {}
    done = 0
    for who, text in lines:
        if who not in VOICES:
            print("sem voz para", who)
            continue
        key = f"{who}|{text.strip()}"
        if args.missing and key in mapping and os.path.exists(os.path.join(ROOT, mapping[key]["file"])):
            continue
        model, rate, gap = VOICES[who]
        if model not in voices:
            voices[model] = model_for(model)
        slug = hashlib.sha1(f"{who}|{text}".encode("utf-8")).hexdigest()[:10]
        fname = f"{who.lower().replace(' ', '_').replace('á', 'a')}_{slug}.ogg"
        x, sr = speak(voices[model], text, rate, 0.06 if gap else 0.22, gap)
        sf.write(os.path.join(OUT_DIR, fname), x, sr, format="OGG", subtype="VORBIS", compression_level=0.8)
        mapping[f"{who}|{text.strip()}"] = {
            "file": f"audio/voz/{fname}",
            "dur": round(len(x) / sr, 2),
            "who": who,
        }
        done += 1
        if done % 20 == 0:
            print(done, "falas", flush=True)

    with open(OUT_MAP, "w", encoding="utf-8") as f:
        json.dump(dict(sorted(mapping.items())), f, ensure_ascii=False, indent=1)
    print("falas geradas:", done, "mapa:", len(mapping))


if __name__ == "__main__":
    main()
