*----------------------------------------------------------------------
* mark.s - tables of the ground
*----------------------------------------------------------------------
MarkFade:					; faded colours
	ds.w	30
GammalHojd:
	dc.w	$0000

*----------------------------------------------------------------------------
* <>0 = something goes out to the right on this line
*----------------------------------------------------------------------------
HogerTab:
	ds.b	201
Octant:
	dc.b	$03,$13,$0b,$17,$07,$1b,$0f,$1f
	dc.b	$00
StegX:						; moved since the last frame
	dc.w	$0000
	dc.w	$0000
StegZ:
	dc.w	$0000
Lista1:						; the one to use now
	dc.l	Rutor1
Lista2:
	dc.l	Rutor2
Antal1:						; number of lines -1
	dc.w	$002b
Antal2:
	dc.w	$0027

*----------------------------------------------------------------------------
* from point (*6), to point (*6). MarkInit makes them.
*----------------------------------------------------------------------------
Rutor1:						; 44
	ds.w	88
Rutor2:						; 40
	ds.w	80
MarkLinjer:					; x1,y1,x2,y2
	ds.w	177
MarkXYZ:					; 44 points
	ds.w	132
MarkRot:					; turned
	ds.w	132
