*----------------------------------------------------------------------
* copper.s - copperlist
*----------------------------------------------------------------------
Copper:						; the logo: 4 planes, 320*86
	dc.w	BPLCON0,$4200			; 4 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	DIWSTRT,$2c81
	dc.w	DIWSTOP,$2cc1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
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
	dc.w	COLOR09,$0222
	dc.w	COLOR10,$0444
	dc.w	COLOR11,$0666
	dc.w	COLOR12,$0888
	dc.w	COLOR13,$0aaa
	dc.w	COLOR14,$0ccc
	dc.w	COLOR15,$0eee
CopLogo:
	dc.w	BPL1PTH,$0000
	dc.w	BPL1PTL,$0000
	dc.w	BPL2PTH,$0000
	dc.w	BPL2PTL,$0000
	dc.w	BPL3PTH,$0000
	dc.w	BPL3PTL,$0000
	dc.w	BPL4PTH,$0000
	dc.w	BPL4PTL,$0000
	dc.w	$8201,$ff00
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	DIWSTRT,$2c71
	dc.w	DIWSTOP,$37d1
	dc.w	DDFSTRT,$0030
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$0014
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0000
CopPlan:
	dc.w	BPL1PTH,$0000
	dc.w	BPL1PTL,$0000
	dc.w	$8301,$ff00
	dc.w	BPLCON0,$1200			; 1 bitplanes
CopText:					; 15 blue colours. The lines are calculated
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$0001
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$0002
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$0003
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$0004
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$0005
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$0006
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$0007
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$0008
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$0009
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$000a
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$000b
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$000c
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$000d
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$000e
	dc.w	$0007,$fffe			; wait line 0
	dc.w	COLOR01,$000f
	dc.w	$ffff,$fffe			; end of list
