*----------------------------------------------------------------------
* vars1.s - variables
*----------------------------------------------------------------------
Octant:
	dc.b	$03,$13,$0b,$17,$07,$1b,$0f,$1f
TextPek:					; the closest line of text
	dc.l	TextTab
Linjer:						; x1,y1,x2,y2 of all lines
	ds.w	1950
Fart:
	dc.w	$0004
Lage:						; position in DjupTab * 4
	dc.w	$0000
