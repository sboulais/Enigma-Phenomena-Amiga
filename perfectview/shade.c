/*----------------------------------------------------------------------
 * shade.c - colours and light
 *----------------------------------------------------------------------*/
#include <math.h>
#include "pv.h"

static Col col(double r, double g, double b) { Col c; c.r = r; c.g = g; c.b = b; return c; }

/* The evening sky. h is 1 at the horizon and 0 straight up. Red takes a high
 * power of it, blue gets what is left. A ray that is exactly level misses
 * everything and stays black, that is the black line at the horizon. */
Col sky(const Scene *s, Vec dir)
{
	double h, red;

	if (!s->skyon || dir.y <= 0)
		return col(0, 0, 0);
	h = 1 - dir.y;
	red = pow(h, s->skypow);
	return col(red, 0, h - red);
}

/* Mandelbrot on the ground, real axis away from us. White at the edge, blue
 * far out, svart i mitten. */
Col ground_colour(const Scene *s, Vec p)
{
	double cr, ci, x = 0, y = 0, t;
	int k;

	if (s->ground == 1)
		return s->gcol;
	cr = s->re0 + s->rez*p.z;
	ci = s->im0 + s->imx*p.x;
	for (k = 2; k < s->maxit; k++) {
		t = x*x - y*y + cr;
		y = 2*x*y + ci;
		x = t;
		if (x*x + y*y > 4) {
			t = (double)k/s->maxit;
			return col(t, t, 1);
		}
	}
	return col(0, 0, 0);
}

/* Ambient + diffuse + phong. In the shadow only the ambient is left. */
Col light_it(const Scene *s, Vec p, Vec n, Vec dir, Col c, int self, int phong)
{
	double k = s->amb, w = 0, d, q;
	Vec l = add(s->light, p, -1), r;

	d = dot(l, n);
	if (d > 0 && !in_shadow(s, p, self)) {
		q = sqrt(dot(l, l));
		k += (self < 0 ? s->gdiff : s->diff)*d/q;
		if (phong && s->spec > 0) {
			r = add(dir, n, -2*dot(dir, n));	/* the mirror ray */
			d = dot(r, l)/q;
			if (d > 0)
				w = s->spec*pow(d, s->shine);
		}
	}
	return col(c.r*k + w, c.g*k + w, c.b*k + w);
}
