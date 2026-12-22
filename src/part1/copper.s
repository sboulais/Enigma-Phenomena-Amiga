*----------------------------------------------------------------------
* copper.s - copperlists
*----------------------------------------------------------------------
Copper1:					; the stars: 3 planes + 1 for the text
	dc.w	BPLCON0,$4200			; 4 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	DIWSTRT,$2471
	dc.w	DIWSTOP,$34d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
CopStar:
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	COLOR03,$0000
	dc.w	COLOR04,$0000
	dc.w	COLOR05,$0000
	dc.w	COLOR06,$0000
	dc.w	COLOR07,$0000
CopText:					; with plane 4 set
	dc.w	COLOR08,$0000
	dc.w	COLOR09,$0222
	dc.w	COLOR10,$0444
	dc.w	COLOR11,$0666
	dc.w	COLOR12,$0888
	dc.w	COLOR13,$0aaa
	dc.w	COLOR14,$0ccc
	dc.w	COLOR15,$0eee
CopPlanes:
	dc.w	BPL1PTH,$0000
	dc.w	BPL1PTL,$0000
	dc.w	BPL2PTH,$0000
	dc.w	BPL2PTL,$0000
	dc.w	BPL3PTH,$0000
	dc.w	BPL3PTL,$0000
CopTextHi:
	dc.w	BPL4PTH
	dc.w	$0000
CopTextLo:
	dc.w	BPL4PTL
	dc.w	$0000
	dc.w	$ffff,$fffe			; end of list
Copper2:					; the logo: 5 planes
	dc.w	BPLCON0,$5200			; 5 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	DIWSTRT,$6981
	dc.w	DIWSTOP,$eec1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
CopLogo:
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	COLOR03,$0000
	dc.w	COLOR04,$0000
	dc.w	COLOR05,$0000
	dc.w	COLOR06,$0000
	dc.w	COLOR07,$0000
	dc.w	COLOR08,$0000
	dc.w	COLOR09,$0000
	dc.w	COLOR10,$0000
	dc.w	COLOR11,$0000
	dc.w	COLOR12,$0000
	dc.w	COLOR13,$0000
	dc.w	COLOR14,$0000
	dc.w	COLOR15,$0000
	dc.w	COLOR16,$0000
	dc.w	COLOR17,$0000
	dc.w	COLOR18,$0000
	dc.w	COLOR19,$0000
	dc.w	COLOR20,$0000
	dc.w	COLOR21,$0000
	dc.w	COLOR22,$0000
	dc.w	COLOR23,$0000
	dc.w	COLOR24,$0000
	dc.w	COLOR25,$0000
	dc.w	COLOR26,$0000
	dc.w	COLOR27,$0000
	dc.w	COLOR28,$0000
	dc.w	COLOR29,$0000
	dc.w	COLOR30,$0000
	dc.w	COLOR31,$0000
CopLogoPl:
	dc.w	BPL1PTH,$0000
	dc.w	BPL1PTL,$0000
	dc.w	BPL2PTH,$0000
	dc.w	BPL2PTL,$0000
	dc.w	BPL3PTH,$0000
	dc.w	BPL3PTL,$0000
	dc.w	BPL4PTH,$0000
	dc.w	BPL4PTL,$0000
	dc.w	BPL5PTH,$0000
	dc.w	BPL5PTL,$0000
	dc.w	$ffff,$fffe			; end of list
