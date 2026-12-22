*----------------------------------------------------------------------
* data.s - font, screen, music
*----------------------------------------------------------------------
Font:						; 20 lines high, 1 plane
	incbin	"gfx/font_320x180x1.raw"	; 7200 bytes

*----------------------------------------------------------------------------
* The two colours of the font picture. The raw saver puts them after the
* picture. Never used here.
*----------------------------------------------------------------------------
FontCols:
	dc.w	$0000,$0eca
Screen:						; 320*212, one plane
	ds.w	4240

*----------------------------------------------------------------------------
* Musik: "Enigma" by Firefox and Tip
*----------------------------------------------------------------------------
Musik:						; NoisePacker module, 24 samples
	incbin	"music/enigma.np"		; 162508 bytes
