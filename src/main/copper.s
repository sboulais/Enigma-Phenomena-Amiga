*----------------------------------------------------------------------
* copper.s - copperlist of the texts
*----------------------------------------------------------------------
Copper:						; 1 plane, 320 pixels
	dc.w	BPLCON0,$1200			; 1 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	DIWSTRT,$2c81
	dc.w	DIWSTOP,$ffc1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
PlaneHi:
	dc.w	BPL1PTH
	dc.w	$0000
PlaneLo:
	dc.w	BPL1PTL
	dc.w	$0000
	dc.w	BPL2PTH,$0000
	dc.w	BPL2PTL,$0000

*----------------------------------------------------------------------------
* One wait and one COLOR01 for each line, filled in by the start of main.s.
*----------------------------------------------------------------------------
RegnCop:					; 212 * 8 bytes
	ds.w	848
CopEnd:
	dc.w	$ffff,$fffe			; end of list
