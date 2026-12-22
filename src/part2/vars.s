*----------------------------------------------------------------------
* vars.s - the rest of the variables
*----------------------------------------------------------------------
CubePos:					; x, y, distance
	dc.w	$0000,$0000,$0fa0
CubeAngle:					; x
	dc.w	$0000
	dc.w	$0000
	dc.w	$0000
SinCos:
	ds.w	6
Matris:
	ds.w	9
YTab:						; y * 120
	ds.w	272
Visas:						; the screen we see
	dc.l	Screen1
Rensas:						; the one that gets cleared
	dc.l	Screen2
Ritas:						; the one we draw in
	dc.l	Screen3
