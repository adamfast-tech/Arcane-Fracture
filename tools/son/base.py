"""Outils communs : écrire un MIDI, le jouer avec FluidR3 (licence MIT), filtrer, mélanger, encoder."""
import os, struct, subprocess, tempfile
import numpy as np
from scipy import ndimage, signal

SR = 44100
BANQUE = '/usr/share/sounds/sf2/FluidR3_GM.sf2'  # apt install fluidsynth fluid-soundfont-gm


def _var(n):
    o = [n & 127]
    while n > 127:
        n >>= 7; o.insert(0, 128 | n & 127)
    return bytes(o)


def midi(notes, bpm, prog, tambour=False, pan=64):
    """notes : (temps, durée, hauteur, force 0 à 1), en temps de la mesure."""
    ch = 9 if tambour else 0; T = 480; ev = []
    for t, d, h, v in notes:
        ev += [(int(round(t * T)), 1, bytes([0x90 | ch, int(h), int(np.clip(v * 127, 1, 127))])), (int(round((t + d) * T)), 0, bytes([0x80 | ch, int(h), 0]))]
    ev.sort(key=lambda e: e[:2])
    b = _var(0) + b'\xff\x51\x03' + struct.pack('>I', int(6e7 / bpm))[1:] + _var(0) + bytes([0xC0 | ch, prog]) + _var(0) + bytes([0xB0 | ch, 10, pan]); p = 0
    for t, _, m in ev:
        b += _var(max(0, t - p)) + m; p = max(p, t)
    b += _var(T * 4) + b'\xff\x2f\x00'
    return b'MThd' + struct.pack('>IHHH', 6, 0, 1, T) + b'MTrk' + struct.pack('>I', len(b)) + b


def joue(notes, bpm, prog, tambour=False, pan=64):
    with tempfile.TemporaryDirectory() as d:
        open(d + '/a.mid', 'wb').write(midi(notes, bpm, prog, tambour, pan))
        subprocess.run(['fluidsynth', '-ni', '-g', '0.7', '-R', '0', '-C', '0', '-r', str(SR), '-O', 'float', '-T', 'raw', '-F', d + '/a.raw', BANQUE, d + '/a.mid'], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return np.fromfile(d + '/a.raw', np.float32).reshape(-1, 2).astype(float)


def filtre(x, bas=None, haut=None, ordre=2):
    """Garde ce qui est entre bas et haut (Hz)."""
    if bas: x = signal.sosfilt(signal.butter(ordre, bas, 'high', fs=SR, output='sos'), x, axis=0)
    if haut: x = signal.sosfilt(signal.butter(ordre, haut, 'low', fs=SR, output='sos'), x, axis=0)
    return x


def sature(x, k):
    return np.tanh(x * k) / np.tanh(k)


def ecrase(x, seuil=.3, ratio=4., att=.004, rel=.12):
    """Compresseur : rapproche les forts et les faibles."""
    e = np.abs(x).max(-1) if x.ndim > 1 else np.abs(x)
    e = signal.lfilter([1 - np.exp(-1 / (SR * rel))], [1, -np.exp(-1 / (SR * rel))], ndimage.maximum_filter1d(e, int(SR * att)))
    g = np.minimum(1, (np.maximum(e, 1e-6) / seuil) ** (1 / ratio - 1))
    return x * (g[:, None] if x.ndim > 1 else g)


def salle(x, duree=1.6, part=.25, clair=5000, graine=1):
    """Réverbération : bruit qui s'éteint, différent à gauche et à droite."""
    r = np.random.default_rng(graine); n = int(SR * duree); t = np.arange(n) / SR
    h = r.normal(size=(n, 2)) * np.exp(-6.9 * t / duree)[:, None]; h = filtre(h, 220, clair); h[:int(.012 * SR)] *= .2; h /= np.sqrt((h ** 2).sum(0))
    return x + part * signal.fftconvolve(x, h, axes=0)[:len(x)]


def ecrit(x, chemin, qualite=4):
    os.makedirs(os.path.dirname(chemin) or '.', exist_ok=True); x = np.asarray(x, np.float32); c = 1 if x.ndim == 1 else 2
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', str(c), '-i', '-', '-c:a', 'libvorbis', '-q:a', str(qualite), '-map_metadata', '-1', chemin], input=x.tobytes(), check=True)
