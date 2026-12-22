*----------------------------------------------------------------------
* vars.s - variables
*----------------------------------------------------------------------

*----------------------------------------------------------------------------
* the good old one
*----------------------------------------------------------------------------
GfxName:
	dc.b	"graphics.library",$00
	dc.b	$00
GfxBase:
	dc.w	$0000
Visas:						; shown
	dc.l	Screen1
Ritas:						; drawn
	dc.l	Screen2
Punkter:					; x,y,z,- of max 150 points
	ds.w	601
YtSort:						; z and number
	ds.w	201
KamX:
	dc.w	$0000
KamY:						; height
	dc.w	$0000
KamZ:
	dc.w	$0000
Fart:
	dc.w	$0000
Vinkel:
	dc.w	$0000
SinCos:
	ds.w	6
Colours:
	dc.w	$0000,$0000,$0000,$0272,$0950,$078a,$0568,$0245
	dc.w	$0f00,$0ff0,$0ddd,$0aaa,$0777,$03a3,$04d4,$033f
