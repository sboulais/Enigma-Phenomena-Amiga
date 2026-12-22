*----------------------------------------------------------------------
* vars.s - variables
*----------------------------------------------------------------------
OldCopper:
	dc.l	$00000000
GfxBase:
	dc.l	$00000000
GfxName:
	dc.b	"graphics.library",$00
	dc.b	$00
FrakBild:					; the picture to show
	dc.l	Fraktal
