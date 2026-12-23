/*----------------------------------------------------------------------
 * ham.c - 4096 colours with six bitplanes
 *
 * Every pixel takes one of 16 colours, or keeps the pixel to the left and
 * changes only its blue, green or red. The palette is always the same, it
 * has nothing to do with the picture.
 *----------------------------------------------------------------------*/
#include "pv.h"

static const unsigned short palette[16] = {
	0x000, 0x500, 0xa00, 0xf00, 0x050, 0x0a0, 0x0f0, 0x005,
	0x00a, 0x00f, 0x550, 0xaa0, 0xff0, 0x555, 0xaaa, 0xfff
};

/* 0-1 to 4 bits. Cut off, not rounded. */
int nibble(double v)
{
	int i = (int)(v*255);

	return i < 0 ? 0 : i > 255 ? 15 : i >> 4;
}

static int dist(const unsigned char *a, int r, int g, int b)
{
	return (a[0]-r)*(a[0]-r) + (a[1]-g)*(a[1]-g) + (a[2]-b)*(a[2]-b);
}

/* Take the closest colour for each pixel. If two are as good, the first one
 * wins: blue, green, red, palette. So a line that doesn't change is all blue. */
void ham_line(const unsigned char (*rgb)[3], int n, unsigned char *code)
{
	int x, i, d, best, r = 0, g = 0, b = 0;

	for (x = 0; x < n; x++) {
		const unsigned char *t = rgb[x];
		int nr = r, ng = g, nb = t[2];

		code[x] = 0x10 | t[2];
		best = dist(t, r, g, t[2]);
		if ((d = dist(t, r, t[1], b)) < best) {
			best = d; code[x] = 0x30 | t[1];
			nr = r; ng = t[1]; nb = b;
		}
		if ((d = dist(t, t[0], g, b)) < best) {
			best = d; code[x] = 0x20 | t[0];
			nr = t[0]; ng = g; nb = b;
		}
		for (i = 0; i < 16; i++) {
			int p = palette[i];

			if ((d = dist(t, p >> 8, p >> 4 & 15, p & 15)) < best) {
				best = d; code[x] = i;
				nr = p >> 8; ng = p >> 4 & 15; nb = p & 15;
			}
		}
		r = nr; g = ng; b = nb;
	}
}

/* What the Amiga shows. */
void ham_show(const unsigned char *code, int n, unsigned char (*rgb)[3])
{
	int x, r = 0, g = 0, b = 0;

	for (x = 0; x < n; x++) {
		int v = code[x] & 15;

		switch (code[x] >> 4) {
		case 0: r = palette[v] >> 8; g = palette[v] >> 4 & 15; b = palette[v] & 15; break;
		case 1: b = v; break;
		case 2: r = v; break;
		case 3: g = v; break;
		}
		rgb[x][0] = r; rgb[x][1] = g; rgb[x][2] = b;
	}
}
