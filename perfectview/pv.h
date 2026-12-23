/*----------------------------------------------------------------------
 * pv.h - PERFECT VIEW, a reconstruction
 *
 * The raytracer behind part 9 of Enigma, invented again from the eight
 * pictures. Not one line of Azatoth's program was on the disk.
 *----------------------------------------------------------------------*/
#ifndef PV_H
#define PV_H

#define MAXOBJ   128		/* spheres in one frame */
#define MAXWORM  8
#define MAXFRAME 64
#define MAXW     400
#define MAXH     400

typedef struct { double x, y, z; } Vec;		/* y is up, z is into the screen */
typedef struct { double r, g, b; } Col;		/* 0 to 1 */

typedef struct {
	Vec	pos;
	double	rad;
	Col	col;
	double	refl;			/* how much of a mirror */
} Sphere;

typedef struct {			/* a worm: spheres on a cosine */
	double	x, z;			/* the highest point */
	double	dx, dz;			/* from one sphere to the next */
	double	base, amp;		/* height = base + amp*cos(angle) */
	double	step;			/* degrees between two spheres */
	int	first, last;		/* numbers of the spheres, 0 = at the top */
	double	size;
	Col	col;
	double	refl;
	double	slip[MAXFRAME];		/* degrees to add in one picture */
} Worm;

typedef struct {
	int	width, height;		/* pixels */
	double	midx, horizon;		/* where the camera looks straight ahead */
	double	focal;			/* distance to the screen in pixels */
	double	aspect;			/* height of a pixel / width */
	Vec	eye;

	int	skyon;			/* 0 = black */
	double	skypow;			/* how fast the red goes away */

	Vec	light;
	double	amb, diff, gdiff;	/* ambient, diffuse for spheres and ground */
	double	spec, shine;		/* phong */

	int	ground;			/* 0 none, 1 one colour, 2 mandelbrot */
	Col	gcol;
	double	grefl;
	int	maxit;
	double	re0, rez, im0, imx;	/* the ground on the complex plane */

	int	depth;			/* of the ray tree */
	int	frames;			/* pictures in the animation */

	Worm	worm[MAXWORM];
	int	nworm;
	Sphere	fix[MAXOBJ];		/* spheres that stand still */
	int	nfix;

	Sphere	obj[MAXOBJ];		/* all spheres of this frame */
	int	nobj;
} Scene;

/* trace.c */
void	frame_setup(Scene *s, int frame);
Col	trace(const Scene *s, Vec from, Vec dir, int depth);
int	in_shadow(const Scene *s, Vec p, int self);
Col	pixel(const Scene *s, double x, double y);

/* shade.c */
Col	sky(const Scene *s, Vec dir);
Col	ground_colour(const Scene *s, Vec p);
Col	light_it(const Scene *s, Vec p, Vec n, Vec dir, Col c, int self, int phong);

/* ham.c */
int	nibble(double v);
void	ham_line(const unsigned char (*rgb)[3], int n, unsigned char *code);
void	ham_show(const unsigned char *code, int n, unsigned char (*rgb)[3]);

/* small things */
static inline Vec vec(double x, double y, double z) { Vec v; v.x = x; v.y = y; v.z = z; return v; }
static inline Vec add(Vec a, Vec b, double k) { return vec(a.x + b.x*k, a.y + b.y*k, a.z + b.z*k); }
static inline double dot(Vec a, Vec b) { return a.x*b.x + a.y*b.y + a.z*b.z; }

#endif
