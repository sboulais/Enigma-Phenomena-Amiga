*----------------------------------------------------------------------
* musvars.s - variables of the player
*----------------------------------------------------------------------
PosPtr:
	dc.l	$00000000
PatPtr:
	dc.l	$00000000
StepPtr:
	dc.l	$00000000
OldLevel6:
	dc.l	$00000000
MusVars:					; counter, speed
	dc.b	$00,$00
	dc.w	$0000
MusDma:
	dc.w	$0000
	dc.w	$0000,$0000
FxJump:						; 13 jump addresses, see InitMusic
	ds.w	26
Channels:					; 4*6 bytes: note, sample, command, parameter, volume
	ds.w	12
	ds.w	12
	ds.w	12
Loops:						; 4*6 bytes: loop pointer and length
	ds.w	12
