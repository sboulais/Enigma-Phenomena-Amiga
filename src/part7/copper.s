*----------------------------------------------------------------------
* copper.s - copperlist
*----------------------------------------------------------------------
Copper:						; 4 planes interleaved, 320*256
	dc.w	BPLCON0,$4200			; 4 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	DIWSTRT,$2c81
	dc.w	DIWSTOP,$2cc1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$0078
	dc.w	BPL2MOD,$0078
CopCols:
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
CopPlanes:
	dc.w	BPL1PTH,$0000
	dc.w	BPL1PTL,$0000
	dc.w	BPL2PTH,$0000
	dc.w	BPL2PTL,$0000
	dc.w	BPL3PTH,$0000
	dc.w	BPL3PTL,$0000
	dc.w	BPL4PTH,$0000
	dc.w	BPL4PTL,$0000
	dc.w	$ffdd,$fffe			; wait line 255
	dc.w	$0b07,$fffe			; wait line 11
CopGolv:					; the blue floor
	dc.w	COLOR00,$0000
	dc.w	$0c07,$fffe			; wait line 12
	dc.w	COLOR00,$0000
	dc.w	$0f07,$fffe			; wait line 15
	dc.w	COLOR00,$0000
	dc.w	$1207,$fffe			; wait line 18
	dc.w	COLOR00,$0000
	dc.w	$1707,$fffe			; wait line 23
	dc.w	COLOR00,$0000
	dc.w	$1f07,$fffe			; wait line 31
	dc.w	COLOR00,$0000
	dc.w	$2807,$fffe			; wait line 40
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
