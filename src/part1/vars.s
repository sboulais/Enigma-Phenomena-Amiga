*----------------------------------------------------------------------
* vars.s - variables
*----------------------------------------------------------------------

*----------------------------------------------------------------------------
* Left from the version that ran from the CLI. All parts have this name in them
* but nobody opens the library any more.
*----------------------------------------------------------------------------
OldCopper:
	dc.l	$00000000
GfxBase:
	dc.l	$00000000
GfxName:
	dc.b	"graphics.library",$00
	dc.b	$00
	dc.w	$000a
Visas:						; screen that is shown
	dc.l	Screen1
Rensas:						; screen that is being cleared
	dc.l	Screen2
Ritas:						; screen to draw in
	dc.l	Screen3
