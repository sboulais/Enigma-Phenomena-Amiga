*----------------------------------------------------------------------
* objects.s - all the objects
*----------------------------------------------------------------------

*============================================================================
* The objects, the same as in part 3 but with one more word:
*
* dc.w	x,y,z			position
* dc.w	0,0,0			own angles
* dc.l	surfaces,balls,lines,points
* dc.w	number of points
* dc.w	0 = no sorting
*============================================================================
Flygplan:					; something that flies. The colours are calculated
	dc.w	0,-300,-200
	ds.w	3
	dc.l	FlygplanYtor
	dc.l	FlygplanBollar
	dc.l	FlygplanLinjer
	dc.l	FlygplanPkt
	dc.w	$0004
	dc.w	$0000
FlygplanYtor:
	dc.b	$02,$01,$00,$ff,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01
	dc.b	$00,$01,$03,$ff,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01
	dc.b	$03,$02,$00,$ff,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$01
	dc.w	SLUT
FlygplanBollar:
	dc.w	SLUT
FlygplanLinjer:
	dc.w	SLUT
FlygplanPkt:
	dc.w	0,-12,-60
	dc.w	48,12,-60
	dc.w	-48,12,-60
	dc.w	0,12,60
Lampa1:						; lamp
	dc.w	-125,0,200
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa2:						; lamp
	dc.w	125,0,560
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa3:						; lamp
	dc.w	-125,0,920
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa4:						; lamp
	dc.w	125,0,1280
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa5:						; lamp
	dc.w	-125,0,1640
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa6:						; lamp
	dc.w	125,0,2000
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa7:						; lamp
	dc.w	-125,0,2360
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa8:						; lamp
	dc.w	125,0,2720
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa9:						; lamp
	dc.w	-125,0,3080
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa10:					; lamp
	dc.w	125,0,3440
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa11:					; lamp
	dc.w	-125,0,3800
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa12:					; lamp
	dc.w	125,0,4160
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa13:					; lamp
	dc.w	-125,0,4520
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
Lampa14:					; lamp
	dc.w	125,0,4880
	ds.w	3
	dc.l	LampYtor
	dc.l	LampBollar
	dc.l	LampLinjer
	dc.l	LampPkt
	dc.w	$0003
	dc.w	$0000
LampYtor:
	dc.w	SLUT
LampBollar:					; kind, point
	dc.b	$00,$02
	dc.w	SLUT
LampLinjer:					; from, to, colour
	dc.b	$00,$01,$0f,$00
	dc.w	SLUT
LampPkt:
	dc.w	0,0,0
	dc.w	0,-100,0
	dc.w	0,-108,0
