*----------------------------------------------------------------------
* tables.s - lines, surfaces and points
*----------------------------------------------------------------------

*----------------------------------------------------------------------------
* the surfaces: numbers of the lines (*6), end with -2
*----------------------------------------------------------------------------
Ytor:						; 2 with 10 lines, 40 with 4
	ds.w	222

*----------------------------------------------------------------------------
* the lines: from (*8), to (*8), colour
*----------------------------------------------------------------------------
Linjer:
	ds.w	300
	dc.w	$0000,$0000,$ffff
RensaAdr:					; where to clear
	dc.l	$00000000
RensaAdr2:
	dc.l	$00000000
	dc.l	$00000000
YTab:						; line * 160
	ds.w	512
XPos:
	dc.w	$00a0
YPos:
	dc.w	$0080
	dc.w	$0000
Vinklar:					; x,y,z
	dc.w	$0000,$0000,$0000
Klot:						; 50 points: x,y,z
	ds.w	150
KlotRot:					; turned: x,y,z,-
	ds.w	200
StudsSteg:
	dc.w	$0003
StudsVinkel:
	dc.w	$0000
Tid:						; frames left
	dc.w	$01f4
FadeLage:
	dc.w	$0000
KlotCols:
	dc.w	$0000,$0210,$0321,$0432,$0543,$0654,$0765,$0876
	dc.w	$0987,$0a98,$0ba9,$0cba,$0dcb,$0edc,$0fed,$0ffe
