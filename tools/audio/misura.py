#!/usr/bin/env python3
"""Misure oggettive dei WAV (picco, RMS, durata, silenzio): non sostituiscono l'ascolto.   misura.py CARTELLA"""
import glob, os, sys, wave
import numpy as np
ko = 0
for f in sorted(glob.glob(os.path.join(sys.argv[1], "**", "*.wav"), recursive=True)):
    w = wave.open(f)
    if w.getsampwidth() != 2:
        print(os.path.basename(f), "non è PCM 16 bit: saltato"); continue
    x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768
    pk, rms = np.abs(x).max() if len(x) else 0, np.sqrt((x ** 2).mean()) if len(x) else 0
    db = lambda v: 20 * np.log10(max(v, 1e-6))
    sat = int((np.abs(x) > 0.999).sum())
    ko += sat > 20
    print(f"{os.path.basename(f):26} {w.getnframes() / w.getframerate():5.2f} s  picco {db(pk):6.1f} dBFS  RMS {db(rms):6.1f} dBFS  {'SATURA ' + str(sat) if sat > 20 else ''}")
sys.exit(1 if ko else 0)
