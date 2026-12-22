*----------------------------------------------------------------------
* copper.s - copperlist
*----------------------------------------------------------------------
Copper:						; hires, 4 planes interleaved, 672*172
	dc.w	BPLCON0,$c200			; 4 bitplanes
	dc.w	BPLCON1,$0000
CopPri:
	dc.w	BPLCON2,$0024
	dc.w	DIWSTRT,$5971
	dc.w	DIWSTOP,$05d1
	dc.w	DDFSTRT,$0034
	dc.w	DDFSTOP,$00d4
	dc.w	BPL1MOD,$00fc
	dc.w	BPL2MOD,$00fc
CopSprites:
	dc.w	SPR0PTH,$0000
	dc.w	SPR0PTL,$0000
	dc.w	SPR1PTH,$0000
	dc.w	SPR1PTL,$0000
	dc.w	SPR2PTH,$0000
	dc.w	SPR2PTL,$0000
	dc.w	SPR3PTH,$0000
	dc.w	SPR3PTL,$0000
	dc.w	SPR4PTH,$0000
	dc.w	SPR4PTL,$0000
	dc.w	SPR5PTH,$0000
	dc.w	SPR5PTL,$0000
	dc.w	SPR6PTH,$0000
	dc.w	SPR6PTL,$0000
	dc.w	SPR7PTH,$0000
	dc.w	SPR7PTL,$0000
	dc.w	COLOR16,$0000
	dc.w	COLOR17,$0000
	dc.w	COLOR18,$0000
CopStars:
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
CopPlanes:
	dc.w	BPL1PTH,$0000
	dc.w	BPL1PTL,$0000
	dc.w	BPL2PTH,$0000
	dc.w	BPL2PTL,$0000
	dc.w	BPL3PTH,$0000
	dc.w	BPL3PTL,$0000
	dc.w	BPL4PTH,$0000
	dc.w	BPL4PTL,$0000
CopFont:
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
	dc.w	$5007,$fffe			; wait line 80
CopBar1:
	dc.w	COLOR00,$0236
	dc.w	$5107,$fffe			; wait line 81
	dc.w	COLOR00,$0457
	dc.w	$5207,$fffe			; wait line 82
	dc.w	COLOR00,$067a
	dc.w	$5307,$fffe			; wait line 83
	dc.w	COLOR00,$089c
	dc.w	$5407,$fffe			; wait line 84
	dc.w	COLOR00,$0abe
	dc.w	$5507,$fffe			; wait line 85
	dc.w	COLOR00,$0cdf
	dc.w	$5607,$fffe			; wait line 86
	dc.w	COLOR00,$089c
	dc.w	$5707,$fffe			; wait line 87
	dc.w	COLOR00,$0458
	dc.w	$5807,$fffe			; wait line 88
	dc.w	COLOR00,$0000
	dc.w	$ffdd,$fffe			; wait line 255
	dc.w	$0507,$fffe			; wait line 5
CopBar2:
	dc.w	COLOR00,$0347
	dc.w	$0607,$fffe			; wait line 6
	dc.w	COLOR00,$0788
	dc.w	$0707,$fffe			; wait line 7
	dc.w	COLOR00,$0bcf
	dc.w	$0807,$fffe			; wait line 8
	dc.w	COLOR00,$09ad
	dc.w	$0907,$fffe			; wait line 9
	dc.w	COLOR00,$078b
	dc.w	$0a07,$fffe			; wait line 10
	dc.w	COLOR00,$0569
	dc.w	$0b07,$fffe			; wait line 11
	dc.w	COLOR00,$0346
	dc.w	$0c07,$fffe			; wait line 12
	dc.w	COLOR00,$0125
	dc.w	$0d07,$fffe			; wait line 13
	dc.w	COLOR00,$0000
	dc.w	$ffff,$fffe			; end of list
