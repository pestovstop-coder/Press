"""Авторская бесшовная карта данных для грунта. Запуск из корня репозитория."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom

N = 1024
rng = np.random.default_rng(12001)


def noise(scale):
    sample = rng.normal(size=(N // scale, N // scale))
    return zoom(sample, scale, mode="grid-wrap", grid_mode=True)


def blur(values, radius):
    return gaussian_filter(values, radius, mode="wrap")


def aggregate():
    # Слоистая порода, комья глины и сколы. Высота и цвет связаны,
    # чтобы в углублениях сохранялась тёмная мелкая фракция.
    ridge = abs(noise(64) + 0.41 * noise(16) + 0.18 * noise(4))
    slow = noise(128) * 0.55 + noise(32) * 0.27
    chips = np.zeros((N, N))
    for _ in range(9600):
        x, y = rng.integers(N, size=2)
        radius = min(24, int(2 + rng.pareto(1.65) * 2.8))
        if slow[y, x] < -0.15 and radius > 4:
            continue
        v, u = np.mgrid[-radius:radius+1, -radius:radius+1]
        # Пересечение неровных граней вместо сферических зёрен.
        a = rng.uniform(0, 6.28)
        facets = [u*np.cos(a+t) + v*np.sin(a+t) + rng.uniform(0, 0.48)*radius
                  for t in (0, 1.15, 2.5, 3.8, 5.2)]
        shape = np.clip(1 - np.maximum.reduce(facets)/radius, 0, 1)
        ix = np.ix_((y+v[:, 0]) % N, (x+u[0]) % N)
        chips[ix] = np.maximum(chips[ix], np.sqrt(shape) * radius**0.69)
    grit = noise(1)
    fine = noise(4) * 0.41 + noise(2) * 0.23 + grit * 0.15
    bed = slow * 1.8 + ridge * 0.82 + noise(8)*0.46 + fine
    h = blur(bed + chips, 0.68)
    cavity = np.minimum(h - blur(h, 4), 0)
    tone = 0.47 + slow*0.075 + fine*0.09 + chips*0.067 + cavity*0.16
    grad = [(np.roll(h, 1, i) - np.roll(h, -1, i))*0.23 + 0.5 for i in (1, 0)]
    return np.dstack((tone, *grad, 0.5 + 0.13*bed + 0.1*chips))


if __name__ == "__main__":
    target = Path("game/assets/mineral.png")
    Image.fromarray((np.clip(aggregate(), 0, 1)*255).astype("uint8")).save(target)
