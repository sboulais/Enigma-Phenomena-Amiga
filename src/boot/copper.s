*----------------------------------------------------------------------
* copper.s - mini copperlist
*----------------------------------------------------------------------
PhaEnd:
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
	ds.w	22
