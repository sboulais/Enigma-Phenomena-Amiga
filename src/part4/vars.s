*----------------------------------------------------------------------
* vars.s - variables
*----------------------------------------------------------------------
Titt:						; turn the head
	dc.w	$0000
KamX:
	dc.w	$0000
KamY:
	dc.w	$ff97
KamZ:
	dc.w	$ff38
Vinkel:						; the way we go
	dc.w	$ffdd
Blick:						; the way we look
	dc.w	$0000
Fart:
	dc.w	$0000
Ljus:						; distance, and then 0-15
	dc.w	$0000
Visas:						; shown
	dc.l	Screen1
Ritas:						; drawn
	dc.l	Screen2
PktRot:						; x,y,z,- of the points in the object
	ds.w	400
Punkter:					; x,y on the screen, z,-
	ds.w	401
YtSort:						; z and number
	ds.w	101
OctantTab:
	dc.b	$03,$13,$0b,$17,$07,$1b,$0f,$1f
