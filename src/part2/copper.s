*----------------------------------------------------------------------
* copper.s - copperlist
*----------------------------------------------------------------------
Copper:						; 3 planes interleaved
	dc.w	BPLCON0,$3200			; 3 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	DIWSTRT,$2481
	dc.w	DIWSTOP,$34c1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$0050
	dc.w	BPL2MOD,$0050
CopCols:
	dc.w	COLOR00,$0000
	dc.w	COLOR01,$0555
	dc.w	COLOR02,$0aaa
	dc.w	COLOR03,$0fff
	dc.w	COLOR04,$022f
	dc.w	COLOR05,$0ff0
	dc.w	COLOR06,$0ddd
	dc.w	COLOR07,$00ff
CopPlanes:
	dc.w	BPL1PTH,$0000
	dc.w	BPL1PTL,$0000
	dc.w	BPL2PTH,$0000
	dc.w	BPL2PTL,$0000
	dc.w	BPL3PTH,$0000
	dc.w	BPL3PTL,$0000
	dc.w	$ffdd,$fffe			; wait line 255
	dc.w	$1001,$ff00

*----------------------------------------------------------------------------
* the scroller: 1 plane with an own window
*----------------------------------------------------------------------------
CopScroll:
	dc.w	BPLCON1
	dc.w	$0000
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	DIWSTRT,$2c71
	dc.w	DIWSTOP,$21d1
	dc.w	DDFSTRT,$0028
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$002e
CopTextHi:
	dc.w	BPL1PTH
	dc.w	$0000
CopTextLo:
	dc.w	BPL1PTL
	dc.w	$0000
CopMetall:					; metal colours, one for each line
	dc.w	$1107,$fffe			; wait line 17
	dc.w	BPLCON0,$1200			; 1 bitplanes
	dc.w	COLOR01,$0223
	dc.w	$1207,$fffe			; wait line 18
	dc.w	COLOR01,$0335
	dc.w	$1307,$fffe			; wait line 19
	dc.w	COLOR01,$0447
	dc.w	$1407,$fffe			; wait line 20
	dc.w	COLOR01,$0559
	dc.w	$1507,$fffe			; wait line 21
	dc.w	COLOR01,$066b
	dc.w	$1607,$fffe			; wait line 22
	dc.w	COLOR01,$077d
	dc.w	$1707,$fffe			; wait line 23
	dc.w	COLOR01,$088e
	dc.w	$1807,$fffe			; wait line 24
	dc.w	COLOR01,$0aae
	dc.w	$1907,$fffe			; wait line 25
	dc.w	COLOR01,$0cce
	dc.w	$1a07,$fffe			; wait line 26
	dc.w	COLOR01,$0eee
	dc.w	$1b07,$fffe			; wait line 27
	dc.w	COLOR01,$0333
	dc.w	$1c07,$fffe			; wait line 28
	dc.w	COLOR01,$0555
	dc.w	$1d07,$fffe			; wait line 29
	dc.w	COLOR01,$0777
	dc.w	$1e07,$fffe			; wait line 30
	dc.w	COLOR01,$0999
	dc.w	$1f07,$fffe			; wait line 31
	dc.w	COLOR01,$0bbb
	dc.w	$2007,$fffe			; wait line 32
	dc.w	COLOR01,$0ddd
	dc.w	$ffff,$fffe			; end of list
