/*----------------------------------------------------------------------
 * trace.c - the rays
 *----------------------------------------------------------------------*/
#include <math.h>
#include "pv.h"

#define EPS	1e-6
#define RAD	(3.14159265358979323846/180)

/* Put out all spheres for one picture. In one turn of the animation every
 * sphere moves to the place of the next one, so picture 8 is picture 0 again.
 *
 * The height is rounded to a whole number. The pictures only fit if you do
 * this, so the heights were written as integers somewhere on the way. */
void frame_setup(Scene *s, int frame)
{
	int i, j;

	s->nobj = 0;
	for (i = 0; i < s->nfix; i++)
		s->obj[s->nobj++] = s->fix[i];
	for (i = 0; i < s->nworm; i++) {
		const Worm *w = &s->worm[i];

		for (j = w->first; j <= w->last && s->nobj < MAXOBJ; j++) {
			double k = j + (frame + 1.0)/s->frames;
			double v = (w->step*k + w->slip[frame])*RAD;
			Sphere *o = &s->obj[s->nobj];

			o->pos = vec(w->x + w->dx*k,
				     w->base + floor(w->amp*cos(v) + 0.5),
				     w->z + w->dz*k);
			o->rad = w->size;
			o->col = w->col;
			o->refl = w->refl;
			if (o->pos.y > -o->rad)		/* helt under marken? strunta i den */
				s->nobj++;
		}
	}
}

/* Distance to a sphere, or 0. dir has the length 1. */
static double hit(const Sphere *o, Vec from, Vec dir)
{
	Vec m = add(o->pos, from, -1);
	double b = dot(m, dir);
	double d = b*b - dot(m, m) + o->rad*o->rad;

	if (d < 0)
		return 0;
	d = sqrt(d);
	if (b - d > EPS)
		return b - d;
	return b + d > EPS ? b + d : 0;
}

/* Is something standing between p and the lamp? */
int in_shadow(const Scene *s, Vec p, int self)
{
	Vec l = add(s->light, p, -1);
	double len = sqrt(dot(l, l)), t;
	int i;

	l = vec(l.x/len, l.y/len, l.z/len);
	for (i = 0; i < s->nobj; i++) {
		if (i == self)
			continue;
		t = hit(&s->obj[i], p, l);
		if (t > 0 && t < len)
			return 1;
	}
	return 0;
}

/* Follow one ray. */
Col trace(const Scene *s, Vec from, Vec dir, int depth)
{
	double best = 1e30, t, refl;
	int i, who = -1;
	Vec p, n;
	Col c, m;

	for (i = 0; i < s->nobj; i++) {
		t = hit(&s->obj[i], from, dir);
		if (t > 0 && t < best) {
			best = t;
			who = i;
		}
	}
	if (s->ground && dir.y < 0) {
		t = -from.y/dir.y;
		if (t > EPS && t < best) {
			best = t;
			who = -2;
		}
	}
	if (who == -1)
		return sky(s, dir);

	p = add(from, dir, best);
	if (who == -2) {
		n = vec(0, 1, 0);
		c = light_it(s, p, n, dir, ground_colour(s, p), -1, 0);
		refl = s->grefl;
	} else {
		const Sphere *o = &s->obj[who];

		n = add(p, o->pos, -1);
		n = vec(n.x/o->rad, n.y/o->rad, n.z/o->rad);
		c = light_it(s, p, n, dir, o->col, who, 1);
		refl = o->refl;
	}
	if (refl > 0 && depth > 1) {
		m = trace(s, add(p, n, EPS), add(dir, n, -2*dot(dir, n)), depth - 1);
		c.r += refl*m.r;
		c.g += refl*m.g;
		c.b += refl*m.b;
	}
	return c;
}

/* The ray through a pixel. No antialiasing, det tar för lång tid. */
Col pixel(const Scene *s, double x, double y)
{
	Vec d = vec(x - s->midx, (s->horizon - y)*s->aspect, s->focal);
	double l = sqrt(dot(d, d));

	return trace(s, s->eye, vec(d.x/l, d.y/l, d.z/l), s->depth);
}
