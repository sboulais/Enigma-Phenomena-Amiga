*----------------------------------------------------------------------
* vars1.s - variables and tables
*----------------------------------------------------------------------
XPos:
	dc.w	$00a0
YPos:
	dc.w	$0080
Vinklar:					; x,y,z
	dc.w	$0000,$0000,$0000
StudsSteg:
	dc.w	$0003
StudsVinkel:
	dc.w	$0000
Box1:						; where to clear, one for each screen
	dc.w	$0000
Box2:
	dc.w	$0000
Box3:
	dc.w	$0000
Octant:
	dc.b	$01,$11,$09,$15,$05,$19,$0d,$1d
Linjer:						; 182 lines: from, to
	ds.w	364
Klot:						; 98 points: x,y,z
	ds.w	294
KlotRot:					; turned: x,y,z,-
	ds.w	392
YTab:						; line * 80
	ds.w	256
Tid:						; frames left
	dc.w	$01f4
FadeLage:
	dc.w	$0000
KlotCols:					; black, front, back, both
	dc.w	$0000,$0f22,$0911,$0f22
