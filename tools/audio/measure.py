# Loudness (ITU-R BS.1770), peaks, loop joins and what a small speaker can play, measured on the finished file
import subprocess

import numpy as np
from scipy.signal import freqz

SR = 44100


def _k_weighting():
    f, gain, q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    k, vh = np.tan(np.pi * f / SR), 10 ** (gain / 20)
    vb, a0 = vh**0.4996667741545416, 1 + k / q + k * k
    shelf = [(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0]
    f, q = 38.13547087602444, 0.5003270373238773
    k = np.tan(np.pi * f / SR)
    a0 = 1 + k / q + k * k
    return shelf, ([1, -2, 1], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0])


SHELF, HIGH_PASS = _k_weighting()


def loop_lufs(x, speed=1.0):
    """How loud a loop is all the way round, played this many times faster than it's stored"""
    hz = np.minimum(np.fft.rfftfreq(len(x), 1 / SR) * speed, SR / 2 * 0.999)
    weight = freqz(*SHELF, worN=hz, fs=SR)[1] * freqz(*HIGH_PASS, worN=hz, fs=SR)[1]
    power = 2 * (abs(np.fft.rfft(x, axis=0) * weight[:, None]) ** 2).sum() / len(x) ** 2
    return -0.691 + 10 * np.log10(power + 1e-20)


def true_peak_db(x):
    n = len(x)
    spectrum = np.fft.rfft(x, axis=0)
    return 20 * np.log10(abs(np.fft.irfft(spectrum, 4 * n, axis=0) * 4).max())


def over_150_hz(x, speed=1.0):
    power = (abs(np.fft.rfft(x, axis=0)) ** 2).sum(1)
    return 100 * power[np.fft.rfftfreq(len(x), 1 / SR) * speed >= 150].sum() / power.sum()


def join(x):
    """The step where a loop comes round, and the 99.9th percentile of its ordinary steps"""
    return abs(x[0] - x[-1]).max(), np.quantile(abs(np.diff(x, axis=0)).max(1), 0.999)


def read(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f64le", "-ar", str(SR), "-ac", "2", "-"], capture_output=True, check=True)
    return np.frombuffer(raw.stdout, "<f8").reshape(-1, 2)


def write_ogg(path, x, quality=6):
    assert abs(x).max() < 1.0, path
    samples = (x * (2**31 - 256)).astype("<i4").tobytes()
    flac = subprocess.run(["ffmpeg", "-v", "error", "-f", "s32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-f", "flac", "-sample_fmt", "s32", "-bits_per_raw_sample", "24", "-"], input=samples, capture_output=True, check=True)
    subprocess.run(["oggenc", "-Q", "-s", "1", "-q", str(quality), "-o", path, "-"], input=flac.stdout, check=True)
