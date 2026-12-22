*----------------------------------------------------------------------
* copper.s - copperlist
*----------------------------------------------------------------------
Copper:						; 4 planes interleaved, 352 pixels
	dc.w	BPLCON0,$4200			; 4 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	DIWSTRT,$5771
	dc.w	DIWSTOP,$ffd1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$0084
	dc.w	BPL2MOD,$0084
CopPlanes:
	dc.w	BPL1PTH,$0000
	dc.w	BPL1PTL,$0000
	dc.w	BPL2PTH,$0000
	dc.w	BPL2PTL,$0000
	dc.w	BPL3PTH,$0000
	dc.w	BPL3PTL,$0000
	dc.w	BPL4PTH,$0000
	dc.w	BPL4PTL,$0000
CopCols:
	dc.w	COLOR00
	dc.w	$0000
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
CopMark:					; 15 colours of the ground, the waits are calculated
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
	dc.w	COLOR02,$0000
	dc.w	$ff07,$fffe			; wait line 255
	dc.w	COLOR00,$0000
	dc.w	$ffdd,$fffe			; wait line 255
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR00,$0000
	dc.w	BPL1MOD,$0088
	dc.w	BPL2MOD,$0088
	dc.w	$ffff,$fffe			; end of list
