# Perfect View, a reconstruction

According to the scroller of part 9, the raytraced fractal in *Enigma* was calculated with Azatoth's own
raytracer, **Perfect View**. It existed in portable C, written with a friend called Peter, and in assembler.

None of it is on the disk. This is a **new program in C**, worked out backwards from the eight pictures. The code,
its structure, and the scene language are invented. The formulas and numbers are measured.

```
make check
```

You need `gcc`, `make`, and Python 3. The pictures take about 0.1 seconds. For viewable files, use
`./pv -p name scenes/enigma.pv enigma.raw`, which also writes `name0.ppm` to `name7.ppm`.

## Result

Share of pixels that show **exactly** the same colour as the original:

| Picture | All | Sky | Ground | Worm |
|---|---|---|---|---|
| 0 | 97.16 % | 99.51 % | 94.12 % | 99.49 % |
| 1 | 97.17 % | 99.53 % | 94.08 % | 99.53 % |
| 2 | 96.09 % | 99.49 % | 93.26 % | 97.29 % |
| 3 | 97.30 % | 99.53 % | 94.37 % | 99.55 % |
| 4 | 97.47 % | 99.57 % | 94.61 % | 99.66 % |
| 5 | 97.37 % | 99.59 % | 94.47 % | 99.53 % |
| 6 | 97.32 % | 99.52 % | 94.45 % | 99.50 % |
| 7 | 97.10 % | 99.54 % | 93.91 % | 99.54 % |
| **mean** | **97.12 %** | **99.53 %** | **94.16 %** | **99.26 %** |

The goal was 95 % in every picture. The program contains no pixels from the original and no list of corrections.
It is not a replacement for the pictures on the disk: `build.py` still uses the original ones.

## What the pictures gave away

**Sky.** With `h` = 1 − the sine of the elevation, red is `h^12` and blue is `h − h^12`.

**Horizon.** One line is black. A ray that is exactly level hits neither the ground nor the sky.

**Ground.** A Mandelbrot set with 16 iterations, `c = (z − 700)/430 + i·x/130`. Red and green are the iteration
number divided by 16, and blue is always full. The inside is black. The ground reflects 30 %.

**One worm, not two.** The two arches belong to the same chain of spheres. It follows a cosine, dives under the
ground, and comes up again. The spheres have radius 25 and are 16 and 40 units apart in x and z.
Their height is `−25 + 90·cos(18°·k)`.

**Whole numbers.** The pictures only fit if each height is rounded to an integer.

**Light.** One lamp at (100, 230, 200), ambient light 0.1, and Phong highlights with exponent 20. Spheres cast
shadows on each other.

**HAM.** Each pixel takes the nearest colour by squared distance. In a tie the order is blue, green, red, palette.
Colours are cut to four bits, not rounded.

### How sure is this?

- **Very likely the original values:** those in `scenes/enigma.pv`. An optimiser with free parameters ended close to
  round numbers. Moving the lamp by only 1 or 2 units, or changing any other light setting, lowers the score.
- **Scale:** a picture can't show absolute size. The camera height of 30 was chosen because it makes the
  other numbers round and the heights whole.
- **A slip:** picture 2 fits best when its angle is 0.5° smaller than the regular step, 6.25° instead of
  6.75°. That could be a typing error, but this is a guess. It is still the weakest picture.
- **Unknown:** how many spheres there were out of sight, and how the original program was organised.

### What is still wrong

Most wrong pixels are on the ground, in thin lines and small patches where a colour changes by one step of 16.
There the exact arithmetic decides, and that of the original is unknown. In HAM one such pixel can also change its
neighbours to the right. A few sphere edges differ by one pixel.

## Counter-check: the deleted picture

The Enigma disk also has remains of a deleted picture with two balls. `scenes/balls.pv` draws it with the
**same program**, and only the scene is different.

- In the 90 surviving lines, 94.6 % of the pixels are exact. This scene was fitted to those lines.
- The first 22 lines survive only as one bitplane, and were **not** used for the fit. 97.0 % of its bits
  agree, but most of them are simply black sky.

This supports the idea that both pictures come from the same raytracer. It also shows that the small ball isn't blue:
it is a black ball with a perfect mirror, and it reflects the blue ground.

## Files

| File | Content |
|---|---|
| `pv.c` | main program, scene reader, output as bitplanes |
| `trace.c` | rays, spheres, shadows, the worm |
| `shade.c` | sky, fractal, light |
| `ham.c` | the HAM encoder |
| `compare.py` | compares with the original pictures |
| `scenes/` | the two scenes |
