/*----------------------------------------------------------------------
 * pv.c - PERFECT VIEW, the main program
 *
 *	pv scene.pv out.raw		HAM bitplanes, the Amiga way
 *	pv -p name scene.pv out.raw	and name0.ppm, name1.ppm... to look at
 *
 * The raw file has the pictures after each other, six bitplanes each, one
 * whole plane at a time. Precis som i Enigma.
 *----------------------------------------------------------------------*/
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "pv.h"

static void die(const char *a, const char *b)
{
	fprintf(stderr, "pv: %s %s\n", a, b);
	exit(1);
}

/* The scene is a text file: a word and its numbers on every line. */
static void read_scene(const char *name, Scene *s)
{
	FILE *f = fopen(name, "r");
	char line[256], w[32];
	double a[12];
	int n, nr = 0;

	if (!f)
		die("can't open", name);
	memset(s, 0, sizeof *s);
	s->aspect = 1;
	s->frames = 1;
	s->depth = 2;
	s->maxit = 16;
	while (fgets(line, sizeof line, f)) {
		nr++;
		line[strcspn(line, "#\r\n")] = 0;
		memset(a, 0, sizeof a);
		n = sscanf(line, "%31s %lf %lf %lf %lf %lf %lf %lf %lf %lf %lf %lf %lf", w,
			a, a+1, a+2, a+3, a+4, a+5, a+6, a+7, a+8, a+9, a+10, a+11) - 1;
		if (n < 0)
			continue;
#define IS(name, count) (!strcmp(w, name) && n == count)
		if (IS("size", 2))		s->width = a[0], s->height = a[1];
		else if (IS("middle", 2))	s->midx = a[0], s->horizon = a[1];
		else if (IS("screen", 1))	s->focal = a[0];
		else if (IS("aspect", 1))	s->aspect = a[0];
		else if (IS("eye", 3))		s->eye = vec(a[0], a[1], a[2]);
		else if (IS("frames", 1))	s->frames = a[0];
		else if (IS("depth", 1))	s->depth = a[0];
		else if (IS("sky", 1))		s->skyon = 1, s->skypow = a[0];
		else if (IS("lamp", 3))		s->light = vec(a[0], a[1], a[2]);
		else if (IS("ambient", 1))	s->amb = a[0];
		else if (IS("diffuse", 2))	s->diff = a[0], s->gdiff = a[1];
		else if (IS("phong", 2))	s->spec = a[0], s->shine = a[1];
		else if (IS("ground", 4)) {
			s->ground = 1;
			s->gcol.r = a[0]; s->gcol.g = a[1]; s->gcol.b = a[2];
			s->grefl = a[3];
		} else if (IS("fractal", 5)) {	/* reflection, iterations, z0, z scale, x scale */
			s->ground = 2;
			s->grefl = a[0];
			s->maxit = a[1];
			s->re0 = -a[2]/a[3];
			s->rez = 1/a[3];
			s->imx = 1/a[4];
		} else if (IS("sphere", 8) && s->nfix < MAXOBJ) {
			Sphere *o = &s->fix[s->nfix++];

			o->pos = vec(a[0], a[1], a[2]);
			o->rad = a[3];
			o->col.r = a[4]; o->col.g = a[5]; o->col.b = a[6];
			o->refl = a[7];
		} else if (IS("worm", 9) && s->nworm < MAXWORM) {
			Worm *o = &s->worm[s->nworm++];

			o->x = a[0]; o->z = a[1];
			o->dx = a[2]; o->dz = a[3];
			o->base = a[4]; o->amp = a[5]; o->step = a[6];
			o->first = a[7]; o->last = a[8];
		} else if (IS("skin", 5) && s->nworm) {	/* the last worm */
			Worm *o = &s->worm[s->nworm-1];

			o->size = a[0];
			o->col.r = a[1]; o->col.g = a[2]; o->col.b = a[3];
			o->refl = a[4];
		} else if (IS("slip", 2) && s->nworm && a[0] >= 0 && a[0] < MAXFRAME) {
			s->worm[s->nworm-1].slip[(int)a[0]] = a[1];
		} else {
			fprintf(stderr, "pv: %s line %d: %s ?\n", name, nr, w);
			exit(1);
		}
	}
	fclose(f);
	if (s->width < 8 || s->width > MAXW || s->width % 8 || s->height < 1 || s->height > MAXH
	    || s->frames < 1 || s->frames > MAXFRAME || s->focal <= 0)
		die("strange numbers in", name);
}

int main(int argc, char **argv)
{
	static Scene s;
	static unsigned char rgb[MAXH][MAXW][3], code[MAXH][MAXW];
	const char *ppm = 0;
	char name[300];
	FILE *out, *f;
	int i, x, y, p, b;

	if (argc == 5 && !strcmp(argv[1], "-p")) {
		ppm = argv[2];
		argv += 2;
		argc -= 2;
	}
	if (argc != 3) {
		fprintf(stderr, "usage: pv [-p name] scene.pv out.raw\n");
		return 1;
	}
	read_scene(argv[1], &s);
	if (!(out = fopen(argv[2], "wb")))
		die("can't write", argv[2]);

	for (i = 0; i < s.frames; i++) {
		frame_setup(&s, i);
		for (y = 0; y < s.height; y++) {
			for (x = 0; x < s.width; x++) {
				Col c = pixel(&s, x, y);

				rgb[y][x][0] = nibble(c.r);
				rgb[y][x][1] = nibble(c.g);
				rgb[y][x][2] = nibble(c.b);
			}
			ham_line((const unsigned char (*)[3])rgb[y], s.width, code[y]);
		}
		for (p = 0; p < 6; p++)			/* bitplan för bitplan */
			for (y = 0; y < s.height; y++)
				for (x = 0; x < s.width; x += 8) {
					int v = 0;

					for (b = 0; b < 8; b++)
						v = v << 1 | (code[y][x+b] >> p & 1);
					putc(v, out);
				}
		if (ppm) {
			snprintf(name, sizeof name, "%s%d.ppm", ppm, i);
			if (!(f = fopen(name, "wb")))
				die("can't write", name);
			fprintf(f, "P6\n%d %d\n255\n", s.width, s.height);
			for (y = 0; y < s.height; y++) {
				ham_show(code[y], s.width, rgb[y]);
				for (x = 0; x < s.width; x++)
					for (b = 0; b < 3; b++)
						putc(rgb[y][x][b]*17, f);
			}
			fclose(f);
		}
	}
	if (fclose(out))
		die("can't write", argv[2]);
	return 0;
}
