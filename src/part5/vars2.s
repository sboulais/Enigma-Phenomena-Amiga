*----------------------------------------------------------------------
* vars2.s - angles, points and tables
*----------------------------------------------------------------------
SinCos:
	ds.w	6
Matris:
	ds.w	9
Vinklar:
	dc.w	$00c8,$0078,$0122
Kula:						; 800 points: x,y,z
	ds.w	2400
Antal:						; number of points/4 -1
	dc.w	$0000
YTab:						; line*40, -128 to 127
	ds.w	128
YMitt:
	ds.w	128
