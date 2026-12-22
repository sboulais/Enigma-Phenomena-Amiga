*----------------------------------------------------------------------
* copper.s - copperlist
*----------------------------------------------------------------------
Copper:						; the logo: 4 planes, 320*28
	dc.w	BPLCON0,$4200			; 4 bitplanes
	dc.w	BPLCON1,$0000
	dc.w	BPLCON2,$0000
	dc.w	DIWSTRT,$3681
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
CopLogo:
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
	dc.w	BPL6PTH,$0000
	dc.w	BPL6PTL,$0000
	dc.w	$5201,$ff00
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	DIWSTRT,$2c81
	dc.w	DIWSTOP,$2cc1
	dc.w	DDFSTRT,$0038
	dc.w	DDFSTOP,$00d0
	dc.w	BPL1MOD,$0000
	dc.w	BPL2MOD,$0000
	dc.w	COLOR00
	dc.w	$0000
	dc.w	COLOR01,$0500
	dc.w	COLOR02,$0a00
	dc.w	COLOR03,$0f00
	dc.w	COLOR04,$0050
	dc.w	COLOR05,$00a0
	dc.w	COLOR06,$00f0
	dc.w	COLOR07,$0005
	dc.w	COLOR08,$000a
	dc.w	COLOR09,$000f
	dc.w	COLOR10,$0550
	dc.w	COLOR11,$0aa0
	dc.w	COLOR12,$0ff0
	dc.w	COLOR13,$0555
	dc.w	COLOR14,$0aaa
	dc.w	COLOR15,$0fff
CopFrak:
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
	dc.w	BPL6PTH,$0000
	dc.w	BPL6PTL,$0000
	dc.w	$6b01,$ff00
CopHam:						; $6a00 when it starts
	dc.w	BPLCON0,$0a00			; 0 bitplanes
CopSlut:					; end of the picture
	dc.w	$ff01,$ff00
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	$ffdd,$fffe			; wait line 255
	dc.w	$1001,$ff00
CopScroll:					; and the scroller
	dc.w	BPLCON1,$0000
	dc.w	BPLCON0,$0200			; 0 bitplanes
	dc.w	DIWSTRT,$2c71
	dc.w	DIWSTOP,$21d1
	dc.w	DDFSTRT,$0028
	dc.w	DDFSTOP,$00d8
	dc.w	BPL1MOD,$002e
CopPlan:
	dc.w	BPL1PTH,$0000
	dc.w	BPL1PTL,$0000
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
