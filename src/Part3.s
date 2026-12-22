*----------------------------------------------------------------------------
* Part3.s - the 3d world
* Part 3: the trip. (first it was a trip to Mars, but they have road signs there)
*
* A 3d world with roads, houses, trees, a windmill, a helicopter... seen from a camera
* that drives along the road. Double buffered, 4 planes interleaved, 352*184.
*
* How a frame is made:
*  1. Mark	the roads: xor lines in plane 1 and one big blitter fill,
* 	and the ground colours in the copperlist
*  2. Objekt	sort the objects, turn them, sort the surfaces, fill them in a
* 	buffer of their own and copy that to the screen
*  3. BytSkarm	wait for the vbl and show it
*
* The whole ride is written as code in Resan, frame by frame.
*----------------------------------------------------------------------------

	include	"hardware.i"

SLUT		equ	$07530		; 30000 = end of a list
NARA		equ	-310		; roads are cut here, in front of the eye

	org	$35500


Start:
	lea	CUSTOM,a6
	move.l	#$ffffffff,BLTAFWM(a6)
	bsr.w	BytSkarm
	lea	Colours(pc),a1
	bsr.w	SattFarger			; colours directly in the copperlist
; polygon buffer and both screens
	lea	PolyBuf,a0
	move.l	#$66ee,d7
.clear
	clr.l	(a0)+
	subq.l	#1,d7
	bgt.s	.clear
	move.l	#Copper,COP1LC(a6)
	bsr.w	Resan				; drive
	rts

*----------------------------------------------------------------------------
* One frame: move the camera forward and draw everything. d7 is saved because
* nearly everybody calls this from a dbf loop.
*----------------------------------------------------------------------------
EnBild:
	move.w	d7,-(sp)
	move.w	Vinkel(pc),d1
	bsr.w	Vinklar				; 0-359
	move.w	d1,Vinkel
	add.w	d1,d1
	lea	SinTab15(pc),a0
	lea	$b4(a0),a1
	move.w	0(a0,d1.w),d0
	move.w	0(a1,d1.w),d1
	muls.w	Fart(pc),d0			; speed * sin
	muls.w	Fart(pc),d1			; speed * cos
	add.l	d0,d0
	add.l	d1,d1
	swap	d0
	swap	d1
	sub.w	d0,KamX
	add.w	d1,KamZ
	bsr.w	Mark
	bsr.w	Objekt
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Vingar				; turn the wings for the next frame
	move.w	(sp)+,d7
	rts

*----------------------------------------------------------------------------
* Turn the wings of the windmill and the two rotors of the helicopter. The new
* points are written straight into the objects.
*----------------------------------------------------------------------------
Vingar:
	move.w	KvarnVinkel(pc),d0
	lea	SinTab15(pc),a1
	lea	$b4(a1),a2
	lea	KvarnVinge(pc),a3
	move.w	#3,d7				; 4 wings
.kvarn
	move.w	d0,d1
	add.w	d1,d1
	move.w	0(a2,d1.w),d2
	move.w	0(a1,d1.w),d3
	muls.w	#50,d2				; radius 50
	muls.w	#50,d3
	add.l	d2,d2
	add.l	d3,d3
	swap	d2
	swap	d3
	addi.w	#-35,d3				; 35 up
	move.w	d2,(a3)+
	move.w	d3,(a3)+
	move.w	#33,(a3)+			; z
	addi.w	#18,d0				; a wing is 18 degrees wide
	bsr.w	Vinklar
	move.w	d0,d1
	add.w	d1,d1
	move.w	0(a2,d1.w),d2
	move.w	0(a1,d1.w),d3
	muls.w	#50,d2
	muls.w	#50,d3
	add.l	d2,d2
	add.l	d3,d3
	swap	d2
	swap	d3
	addi.w	#-35,d3
	move.w	d2,(a3)+
	move.w	d3,(a3)+
	move.w	#33,(a3)+
	addi.w	#72,d0				; 18 + 72 = 90
	bsr.w	Vinklar
	dbf	d7,.kvarn
	addq.w	#5,d0				; 5 degrees every frame
	bsr.w	Vinklar
	move.w	d0,KvarnVinkel
	move.w	RotorVinkel(pc),d0
	lea	Rotor1(pc),a3
	lea	Rotor2(pc),a4
	move.w	#2,d7				; 3 blades
.heli
	move.w	d0,d1
	add.w	d1,d1
	move.w	0(a2,d1.w),d2
	move.w	0(a1,d1.w),d3
	muls.w	#45,d2				; radius 45
	muls.w	#45,d3
	add.l	d2,d2
	add.l	d3,d3
	swap	d2
	swap	d3
	move.w	d2,d4
	move.w	d3,d5
	addi.w	#-50,d4				; front rotor, 50 from the middle
	move.w	d4,(a3)+
	move.w	d4,(a4)+
	move.w	#-32,(a3)+			; 32 up
	move.w	#-32,(a4)+
	move.w	d5,(a3)+
	move.w	d5,(a4)+
	neg.w	d3				; the back rotor goes the other way
	addi.w	#35,d2				; 35 behind
	move.w	d2,$24(a3)			; the points of the back rotor come 36 bytes later
	move.w	d2,$24(a4)
	move.w	#-27,$26(a3)
	move.w	#-27,$26(a4)
	move.w	d3,$28(a3)
	move.w	d3,$28(a4)
	addi.w	#20,d0				; 20 degrees wide
	bsr.w	Vinklar
	move.w	d0,d1
	add.w	d1,d1
	move.w	0(a2,d1.w),d2
	move.w	0(a1,d1.w),d3
	muls.w	#45,d2
	muls.w	#45,d3
	add.l	d2,d2
	add.l	d3,d3
	swap	d2
	swap	d3
	move.w	d2,d4
	move.w	d3,d5
	addi.w	#-50,d4
	move.w	d4,(a3)+
	move.w	d4,(a4)+
	move.w	#-32,(a3)+
	move.w	#-32,(a4)+
	move.w	d5,(a3)+
	move.w	d5,(a4)+
	neg.w	d3
	addi.w	#35,d2
	move.w	d2,$24(a3)
	move.w	d2,$24(a4)
	move.w	#-27,$26(a3)
	move.w	#-27,$26(a4)
	move.w	d3,$28(a3)
	move.w	d3,$28(a4)
	addi.w	#100,d0				; 20 + 100 = 120
	bsr.w	Vinklar
	dbf	d7,.heli
	addi.w	#16,d0				; 16 degrees every frame
	bsr.w	Vinklar
	move.w	d0,RotorVinkel
	rts

	include	"part3/vars1.s"

*============================================================================
* THE TRIP. Every move of the camera and the objects from start to end.
*
* HojdTill	d0 = new height	d1 = frames per step	d2 = step	d3 = turn
* FartTill	d0 = new speed	d1 = frames per step	d2 = step	d3 = turn
* Kor		d7 = frames, just go on
*
* (y is upside down: -370 is high up in the air)
*============================================================================
Resan:
	move.w	#30,KamX
	move.w	#-370,KamY			; high
	move.w	#$ecf0,KamZ			; far away
	move.w	#30,Fart
	move.w	#0,Vinkel			; straight ahead
	move.w	#0,Raknare
; come down from the sky and land slower and slower
	move.w	#-60,d0
	move.w	#1,d1
	move.w	#2,d2
	moveq	#0,d3
	bsr.w	HojdTill
	move.w	#-53,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	HojdTill
	move.w	#-47,d0
	move.w	#2,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	HojdTill
	move.w	#-45,d0
	move.w	#3,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	HojdTill
; brake to 10 and wait for the first corner
	move.w	#10,d0
	move.w	#4,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	move.w	#89,d7
.corner1
	bsr.w	EnBild
	addq.w	#1,Vinkel
	cmp.w	#19,d7
	bgt.s	.c1				; the last 20 frames: down to the road
	addq.w	#1,KamY
.c1
	dbf	d7,.corner1
; full speed to the crossing and stop
	move.w	#29,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	bsr.w	EnBild
	move.w	#0,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
; one whole turn to look around, and then 90 degrees to the left (450 degrees)
	move.w	#22,d7
.look1
	bsr.w	EnBild
	subq.w	#2,Vinkel
	subq.w	#1,KamY
	dbf	d7,.look1
	move.w	#178,d7
.look2
	bsr.w	EnBild
	subq.w	#2,Vinkel
	dbf	d7,.look2
	move.w	#22,d7
.look3
	bsr.w	EnBild
	subq.w	#2,Vinkel
	cmp.w	#14,d7
	bgt.s	.l3				; down again
	addq.w	#1,KamY
.l3
	dbf	d7,.look3
; away from here
	move.w	#30,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	move.w	#130,d7				; 130 frames
	bsr.w	Kor
	move.w	#0,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	move.w	#10,d7
	bsr.w	Kor
; fly over the house with the flag, turning
	move.w	#-122,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#-2,d3
	bsr.w	HojdTill
	move.w	#25,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	move.w	#75,d7
	bsr.w	Kor
	move.w	#-77,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#-1,d3
	bsr.w	HojdTill
	move.w	#36,d7
	bsr.w	Kor
	move.w	#-32,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#1,d3
	bsr.w	HojdTill
	move.w	#10,d7
	bsr.w	Kor
; stop in front of the gate
	move.w	#0,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
; the gate opens: turn its points around the left post
	move.w	#106,d7
.gate
	bsr.w	EnBild
	move.w	d7,d0
	subi.w	#17,d0				; 90 degrees and then wait
	bsr.w	Vinklar
	add.w	d0,d0
	lea	SinTab15(pc),a1
	lea	$b4(a1),a2
	lea	BomPkt(pc),a3			; the points of the gate
	move.w	0(a2,d0.w),d1
	move.w	0(a1,d0.w),d2
	muls.w	#-170,d1			; length 170
	muls.w	#170,d2
	add.l	d1,d1
	add.l	d2,d2
	swap	d1
	swap	d2
	move.w	d1,d3
	move.w	d2,d4
	asr.w	#1,d3
	asr.w	#1,d4
	addi.w	#-85,d2
	addi.w	#-85,d4
	move.w	d2,$24(a3)
	move.w	d1,$28(a3)			; hela bommen
	move.w	d4,$18(a3)			; and the half one
	move.w	d3,$1c(a3)
	dbf	d7,.gate
; drive through it, slowly
	move.w	#7,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	move.w	#26,d7
	bsr.w	Kor
	move.w	#0,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
; up, and turn around at the windmill
	move.w	#-122,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#-2,d3
	bsr.w	HojdTill
	move.w	#89,d7
.turn
	bsr.w	EnBild
	subq.w	#2,Vinkel
	dbf	d7,.turn
; now backwards...
	move.w	#-25,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#-2,d3
	bsr.w	FartTill
; ...and away to the helicopter
	move.w	#34,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#-2,d3
	bsr.w	FartTill
	move.w	#13,d7
	bsr.w	Kor
	move.w	#-19,d0
	move.w	#1,d1
	move.w	#2,d2
	moveq	#0,d3
	bsr.w	HojdTill
	move.w	#0,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
; look at the helicopter
	move.w	#66,d7
.heli
	bsr.w	EnBild
	subq.w	#1,Vinkel
	dbf	d7,.heli
	move.w	#50,d7				; start the engine
	bsr.w	Kor
; and it takes off !
	move.w	#2,d7
.lift1
	bsr.w	EnBild
	subq.w	#1,Heli+2
	dbf	d7,.lift1
	move.w	#5,d7
.lift2
	bsr.w	EnBild
	subq.w	#2,Heli+2
	dbf	d7,.lift2
	move.w	#11,d7
.lift3
	bsr.w	EnBild
	addq.w	#1,Heli
	subq.w	#2,Heli+2
	dbf	d7,.lift3
	move.w	#9,d7
.lift4
	bsr.w	EnBild
	addq.w	#1,Heli
	subq.w	#1,Heli+2
	dbf	d7,.lift4
	move.w	#59,d7

*----------------------------------------------------------------------------
* Here the helicopter leans to one side while it flies away. It is turned too, so
* this is EnBild once more but with RoteraPkt in the middle.
*----------------------------------------------------------------------------
.bank
	move.w	d7,-(sp)
	move.w	Vinkel(pc),d1
	bsr.w	Vinklar
	move.w	d1,Vinkel
	add.w	d1,d1
	lea	SinTab15(pc),a0
	lea	$b4(a0),a1
	move.w	0(a0,d1.w),d0
	move.w	0(a1,d1.w),d1
	muls.w	Fart(pc),d0
	muls.w	Fart(pc),d1
	add.l	d0,d0
	add.l	d1,d1
	swap	d0
	swap	d1
	sub.w	d0,KamX
	add.w	d1,KamZ
	bsr.w	Vingar
	moveq	#0,d0
	moveq	#0,d1
	move.w	HeliLut(pc),d2			; how much it leans
	lea	SinTab15(pc),a1
	add.w	d2,d2
	move.w	0(a1,d2.w),d2
	muls.w	#30,d2				; max 30 degrees
	add.l	d2,d2
	swap	d2
	lea	HeliOrg(pc),a1			; from the original...
	lea	HeliPkt(pc),a2			; ...to the one on the screen
	move.w	#44,d7				; 44 points
	bsr.w	RoteraPkt
	bsr.w	Mark
	bsr.w	Objekt
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	move.w	(sp)+,d7
	move.w	#60,d0				; faster and faster
	sub.w	d7,d0
	add.w	d0,Heli
	cmp.w	#40,d7
	blt.s	.full				; leaning only the first 20 frames
	addq.w	#1,HeliLut
.full
	dbf	d7,.bank
; put it up in the sky
	move.w	#-2000,Heli+2
; go up, turn and slow down to nothing
	move.w	#120,d7
.up
	bsr.w	EnBild
	subq.w	#1,Raknare
	bgt.s	.sl
	move.w	#3,Raknare			; one step slower every third frame
	subq.w	#1,Fart
.sl
	subq.w	#1,KamY
	tst.w	d7
	bne.s	.sl2
	subq.w	#1,Vinkel
.sl2
	addq.w	#2,Vinkel
	dbf	d7,.up
; back to the road
	move.w	#27,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	move.w	#-35,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	HojdTill
	move.w	#0,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
; and what is this ? a man on a flying carpet !
	move.w	#-74,Matta+2
	move.w	#100,d7
.carpet1
	bsr.w	EnBild
	subq.w	#3,Matta
	dbf	d7,.carpet1
	move.w	#60,d7
.carpet2
	bsr.w	EnBild
	subq.w	#3,Matta
	subq.w	#1,Vinkel
	dbf	d7,.carpet2
	move.w	#16,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#-1,d3
	bsr.w	FartTill
	move.w	#14,d7
.carpet3
	bsr.w	EnBild
	subq.w	#5,Matta
	subq.w	#2,Matta+4
	subq.w	#1,Vinkel
	dbf	d7,.carpet3
	move.w	#75,d7
.carpet4
	bsr.w	EnBild
	move.w	MattaFart(pc),d0		; he is in a hurry
	sub.w	d0,Matta
	subq.w	#3,Matta+4
	subq.w	#1,KamY
	addq.w	#1,MattaFart
	dbf	d7,.carpet4
	move.w	#181,d7
.back
	bsr.w	EnBild
	subq.w	#1,Vinkel
	dbf	d7,.back
	move.w	#105,d7
	bsr.w	Kor
	move.w	#84,d7
.back2
	bsr.w	EnBild
	subq.w	#1,Vinkel
	dbf	d7,.back2
	move.w	#25,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	move.w	#72,d7
	bsr.w	Kor
	move.w	#-24,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#1,d3
	bsr.w	FartTill
	move.w	#0,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#1,d3
	bsr.w	FartTill
; now we stand beside the road and look at the traffic
	move.w	#74,d7
.wait
	bsr.w	EnBild
	addq.w	#1,Vinkel
	dbf	d7,.wait
; 1. the plane comes on the road...
	move.w	#30,Plan
	move.w	#-15,Plan+2
	move.w	#$e88,Plan+4
	move.w	#99,d7
.plane1
	bsr.w	EnBild
	subi.w	#20,Plan+4
	dbf	d7,.plane1
; ...lifts, and we turn the head after it
	clr.w	Raknare
	move.w	#20,TrafikFart
	move.w	#59,d7
.plane2
	bsr.w	EnBild
	subq.w	#1,Plan+2
	subi.w	#23,Plan+4
	addq.w	#3,Raknare
	lea	SinTab15(pc),a1
	move.w	Raknare(pc),d0
	add.w	d0,d0
	move.w	0(a1,d0.w),d0
	muls.w	#4,d0				; sin*4 = soft start and stop
	add.l	d0,d0
	swap	d0
	sub.w	d0,Vinkel
	cmp.w	#15,d7
	bge.s	.p2				; faster and faster
	move.w	TrafikFart(pc),d0
	sub.w	d0,Plan+4
	addq.w	#1,TrafikFart
.p2
	dbf	d7,.plane2
	move.w	#29,d7
.plane3
	bsr.w	EnBild
	subq.w	#1,Plan+2
	move.w	TrafikFart(pc),d0
	sub.w	d0,Plan+4
	addq.w	#1,TrafikFart
	dbf	d7,.plane3
; turn back again
	clr.w	Raknare
	move.w	#59,d7
.plane4
	bsr.w	EnBild
	addq.w	#3,Raknare
	lea	SinTab15(pc),a1
	move.w	Raknare(pc),d0
	add.w	d0,d0
	move.w	0(a1,d0.w),d0
	muls.w	#4,d0
	add.l	d0,d0
	swap	d0
	add.w	d0,Vinkel
	dbf	d7,.plane4
; 2. the man on the carpet once more, turned so we see his front
	lea	MattaOrg(pc),a1
	lea	MattaPkt(pc),a2
	moveq	#15,d0
	moveq	#90,d1
	moveq	#0,d2
	move.w	#14,d7
	bsr.w	RoteraPkt
	move.w	#30,Matta
	move.w	#-75,Matta+2
	move.w	#$e88,Matta+4
	move.w	#99,d7
.man1
	bsr.w	EnBild
	subi.w	#20,Matta+4
	dbf	d7,.man1
	clr.w	Raknare
	move.w	#20,TrafikFart
	move.w	#59,d7
.man2
	bsr.w	EnBild
	subq.w	#1,Matta+2
	subi.w	#23,Matta+4
	addq.w	#3,Raknare
	lea	SinTab15(pc),a1
	move.w	Raknare(pc),d0
	add.w	d0,d0
	move.w	0(a1,d0.w),d0
	muls.w	#4,d0
	add.l	d0,d0
	swap	d0
	sub.w	d0,Vinkel
	cmp.w	#15,d7
	bge.s	.m2
	move.w	TrafikFart(pc),d0
; (wrong object !! Plan+4 should be Matta+4)
	sub.w	d0,Plan+4
	addq.w	#1,TrafikFart

*----------------------------------------------------------------------------
* Oops: this should be Matta+4. I copied the plane and forgot to change it.
*----------------------------------------------------------------------------
.m2
	dbf	d7,.man2
	move.w	#29,d7
.man3
	bsr.w	EnBild
	subq.w	#1,Matta+2
	move.w	TrafikFart(pc),d0
	sub.w	d0,Matta+4
	addq.w	#1,TrafikFart
	dbf	d7,.man3
	clr.w	Raknare
	move.w	#59,d7
.man4
	bsr.w	EnBild
	addq.w	#3,Raknare
	lea	SinTab15(pc),a1
	move.w	Raknare(pc),d0
	add.w	d0,d0
	move.w	0(a1,d0.w),d0
	muls.w	#4,d0
	add.l	d0,d0
	swap	d0
	add.w	d0,Vinkel
	dbf	d7,.man4
; 3. the helicopter, very low
	lea	HeliOrg(pc),a1
	lea	HeliPkt(pc),a2
	moveq	#10,d0
	move.w	#270,d1
	moveq	#0,d2
	move.w	#44,d7
	bsr.w	RoteraPkt
	move.w	#30,Heli
	move.w	#-40,Heli+2
	move.w	#3500,Heli+4
	move.w	#94,d7
.low1
	bsr.w	EnBild
	subi.w	#20,Heli+4
	lea	HeliOrg(pc),a1
	lea	HeliPkt(pc),a2
	moveq	#10,d0
	move.w	#270,d1
	moveq	#0,d2
	move.w	d7,-(sp)
	move.w	#44,d7
	bsr.w	RoteraPkt
	move.w	(sp)+,d7
	dbf	d7,.low1
	clr.w	Raknare
	move.w	#20,TrafikFart
	move.w	#59,d7
.low2
	bsr.w	EnBild
	subq.w	#1,Heli+2
	subi.w	#23,Heli+4
	addq.w	#3,Raknare
	lea	SinTab15(pc),a1
	move.w	Raknare(pc),d0
	add.w	d0,d0
	move.w	0(a1,d0.w),d0
	muls.w	#4,d0
	add.l	d0,d0
	swap	d0
	sub.w	d0,Vinkel
	lea	HeliOrg(pc),a1
	lea	HeliPkt(pc),a2
	moveq	#10,d0
	move.w	#270,d1
	moveq	#0,d2
	move.w	d7,-(sp)
	move.w	#44,d7
	bsr.w	RoteraPkt
	move.w	(sp)+,d7
	cmp.w	#15,d7
	bge.s	.lo2
	move.w	TrafikFart(pc),d0
; (the same mistake here, Heli+4 it should be)
	sub.w	d0,Plan+4
	addq.w	#1,TrafikFart
.lo2
	dbf	d7,.low2
	move.w	#29,d7
.low3
	bsr.w	EnBild
	subq.w	#1,Heli+2
	move.w	TrafikFart(pc),d0
	sub.w	d0,Heli+4
	addq.w	#1,TrafikFart
	lea	HeliOrg(pc),a1
	lea	HeliPkt(pc),a2
	moveq	#10,d0
	move.w	#270,d1
	moveq	#0,d2
	move.w	d7,-(sp)
	move.w	#44,d7
	bsr.w	RoteraPkt
	move.w	(sp)+,d7
	dbf	d7,.low3
	clr.w	Raknare
	move.w	#59,d7
.low4
	bsr.w	EnBild
	addq.w	#3,Raknare
	lea	SinTab15(pc),a1
	move.w	Raknare(pc),d0
	add.w	d0,d0
	move.w	0(a1,d0.w),d0
	muls.w	#4,d0
	add.l	d0,d0
	swap	d0
	add.w	d0,Vinkel
	dbf	d7,.low4
; and home again
	clr.w	Raknare
	move.w	#20,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	move.w	#-84,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#1,d3
	bsr.w	HojdTill
	move.w	#-45,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	HojdTill
	move.w	#55,d7
	bsr.w	Kor
	move.w	#0,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	move.w	#180,d7
.home
	bsr.w	EnBild
	addq.w	#1,Vinkel
	dbf	d7,.home
; vamoose !
	move.w	#40,d0
	move.w	#2,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	FartTill
	move.w	#-5000,Matta+2			; hide everything that flies behind us
	move.w	#-5000,Heli+2
	move.w	#-5000,Plan+2
	move.w	#30,d7
	bsr.w	Kor
; up in the sky until the ground is gone
	move.w	#-400,d0
	move.w	#1,d1
	move.w	#1,d2
	moveq	#0,d3
	bsr.w	HojdTill
	rts

	include	"part3/vars2.s"

*----------------------------------------------------------------------------
* Kör rakt fram d7 frames.
*----------------------------------------------------------------------------
Kor:
	subq.w	#1,d7
.loop
	bsr.w	EnBild
	dbf	d7,.loop
	rts

*----------------------------------------------------------------------------
* Go to the height d0 without jumps: d2 steps every d1 frame, and turn d3 degrees
* every frame.
*----------------------------------------------------------------------------
HojdTill:
	move.w	d0,HojdNy
	move.w	d1,HojdTid
	subq.w	#1,d2
	move.w	d2,HojdSteg
	move.w	d3,HojdSvang
.loop
	bsr.w	EnBild
	move.w	HojdSvang(pc),d0
	add.w	d0,Vinkel
	subq.w	#1,Raknare
	bgt.s	.loop
	move.w	HojdTid(pc),Raknare
	move.w	HojdNy(pc),d0
	move.w	HojdSteg(pc),d7
.step
	moveq	#1,d1
	cmp.w	KamY(pc),d0
	beq.s	.done				; framme
	bgt.s	.add
	neg.w	d1
.add
	add.w	d1,KamY
	dbf	d7,.step
	bra.s	.loop
.done
	rts

	include	"part3/hojdvars.s"

*----------------------------------------------------------------------------
* The same for the speed.
*----------------------------------------------------------------------------
FartTill:
	move.w	d0,FartNy
	move.w	d1,FartTid
	subq.w	#1,d2
	move.w	d2,FartSteg
	move.w	d3,FartSvang
.loop
	bsr.w	EnBild
	move.w	FartSvang(pc),d0
	add.w	d0,Vinkel
	subq.w	#1,Raknare
	bgt.s	.loop
	move.w	FartTid(pc),Raknare
	move.w	FartNy(pc),d0
	move.w	FartSteg(pc),d7
.step
	moveq	#1,d1
	cmp.w	Fart(pc),d0
	beq.s	.done
	bgt.s	.add
	neg.w	d1
.add
	add.w	d1,Fart
	dbf	d7,.step
	bra.s	.loop
.done
	rts

	include	"part3/fartvars.s"

*============================================================================
* The ground and the roads.
*
* All edges of the roads are turned, cut in front of the eye, cut at the sides of
* the screen and drawn with xor in plane 1. Then the blitter fills everything at once,
* no matter how many roads we have.
*============================================================================
Mark:
	lea	RoadXYZ(pc),a1
	lea	RoadRot(pc),a2
	move.w	Vinkel(pc),d1
	addi.w	#90,d1				; 0 degrees is along the z axis
	bsr.w	Vinklar
	lea	SinTab15(pc),a4
	lea	$b4(a4),a5
	add.w	d1,d1
	lea	SinCos(pc),a0
	move.w	0(a5,d1.w),(a0)
	move.w	0(a4,d1.w),2(a0)
	movem.w	KamX(pc),a4-a5
	move.w	KamZ(pc),d6
	move.w	#27,d7				; 28 points
.rot
	movem.w	(a1)+,d0-d2
	sub.w	a4,d0
	sub.w	a5,d1
	sub.w	d6,d2
	move.w	(a0),d3
	muls.w	d2,d3
	move.w	2(a0),d4
	muls.w	d0,d4
	sub.l	d4,d3
	add.l	d3,d3
	swap	d3
	muls.w	2(a0),d2
	muls.w	(a0),d0
	add.l	d0,d2
	add.l	d2,d2
	swap	d2
	move.w	d3,d0
	movem.w	d0-d2,(a2)
	addq.w	#6,a2
	dbf	d7,.rot
	bsr.w	WaitBlit
	move.w	#$b0,BLTCMOD(a6)		; 4 planes * 44
	move.w	#$b0,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	lea	RoadLines(pc),a0		; the edges
	move.l	Ritas(pc),a1
	move.w	#176,a2
	move.w	#100,a3
	lea	Octant(pc),a5
	move.w	#27,d7				; 28 edges
.edge
	lea	RoadRot(pc),a4
	movem.w	(a0)+,d2-d3
	movem.w	0(a4,d2.w),d0-d2
	movem.w	0(a4,d3.w),d3-d5
	cmp.w	d2,d5				; put the far one in d3-d5
	bge.s	.near
	exg	d0,d3
	exg	d1,d4
	exg	d2,d5
.near
	cmp.w	#NARA,d2
	bge.s	.proj
	cmp.w	#NARA,d5			; both behind us
	blt.w	.next
; cut the line at z = -310
	sub.w	d3,d0
	sub.w	d4,d1
	sub.w	d5,d2
	move.w	#NARA,d6
	sub.w	d5,d6
	muls.w	d6,d0
	divs.w	d2,d0
	muls.w	d6,d1
	divs.w	d2,d1
	add.w	d3,d0
	add.w	d4,d1
	move.w	#NARA,d2
.proj
	muls.w	#400,d0				; perspective, 400
	muls.w	#400,d1
	addi.w	#400,d2
	divs.w	d2,d0
	divs.w	d2,d1
	add.w	a2,d0
	add.w	a3,d1
	muls.w	#400,d3
	muls.w	#400,d4
	addi.w	#400,d5
	divs.w	d5,d3
	divs.w	d5,d4
	add.w	a2,d3
	add.w	a3,d4
	move.w	d3,d2
	move.w	d4,d3
	cmp.w	d1,d3				; draw downwards
	bge.s	.down
	exg	d0,d2
	exg	d1,d3
.down
	cmp.w	#$15f,d0
	ble.s	.left
	cmp.w	#$15f,d2			; both to the right: nothing
	bgt.w	.next
.left
	tst.w	d0
	bge.s	.left2
	tst.w	d2				; both to the left: nothing
	blt.w	.next
; cut at the left side: the rest is drawn along the edge x = 0
	moveq	#0,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d1,d6
	sub.w	d0,d4
	sub.w	d0,d5
	bne.s	.x1
	moveq	#0,d4
	bra.s	.x2
.x1
	muls.w	d6,d4
	divs.w	d5,d4
.x2
	add.w	d1,d4
	moveq	#0,d0
	move.w	d4,d1
.left2
	tst.w	d2
	bge.s	.right
	moveq	#0,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d1,d6
	sub.w	d0,d4
	sub.w	d0,d5
	bne.s	.x3
	moveq	#0,d4
	bra.s	.x4
.x3
	muls.w	d6,d4
	divs.w	d5,d4
.x4
	add.w	d1,d4
	moveq	#0,d2
	move.w	d4,d3
.right
	cmp.w	#$15f,d0
	blt.s	.right2
; cut at the right side. Here nothing is drawn, but the fill must start at the
; right line, so remember every line where the edge leaves the screen
	move.w	#$15f,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d1,d6
	sub.w	d0,d4
	sub.w	d0,d5
	bne.s	.x5
	moveq	#0,d4
	bra.s	.x6
.x5
	muls.w	d6,d4
	divs.w	d5,d4
.x6
	add.w	d1,d4
	move.w	#$15f,d0
	move.w	d4,d1
	cmp.w	#100,d4				; the horizon
	bge.s	.x7
	move.w	#100,d4
.x7
	cmp.w	#183,d4
	ble.s	.x8				; last line
	move.w	#183,d4
.x8
	lea	HogerTab(pc),a4
	not.b	1(a4,d4.w)			; an even number of times = nothing
.right2
	cmp.w	#$15f,d2
	blt.s	.top
	move.w	#$15f,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d1,d6
	sub.w	d0,d4
	sub.w	d0,d5
	bne.s	.x9
	moveq	#0,d4
	bra.s	.x10
.x9
	muls.w	d6,d4
	divs.w	d5,d4
.x10
	add.w	d1,d4
	move.w	#$15f,d2
	move.w	d4,d3
	cmp.w	#100,d4
	bge.s	.x11
	move.w	#100,d4
.x11
	cmp.w	#183,d4
	ble.s	.x12
	move.w	#183,d4
.x12
	lea	HogerTab(pc),a4
	not.b	1(a4,d4.w)
.top
	cmp.w	#100,d3				; above the horizon ?
	blt.w	.next
	cmp.w	#183,d1				; below the screen ?
	bgt.w	.next
	cmp.w	#100,d1
	bge.s	.bottom
	moveq	#0,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d0,d5
	sub.w	d1,d4
	sub.w	d1,d6
	bne.s	.y1
	moveq	#0,d4
	bra.s	.y2
.y1
	muls.w	d5,d4
	divs.w	d6,d4
.y2
	add.w	d0,d4
	move.w	d4,d0
	moveq	#0,d1
.bottom
	cmp.w	#183,d3
	blt.s	.draw
	move.w	#183,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d0,d5
	sub.w	d1,d4
	sub.w	d1,d6
	bne.s	.y3
	moveq	#0,d4
	bra.s	.y4
.y3
	muls.w	d5,d4
	divs.w	d6,d4
.y4
	add.w	d0,d4
	move.w	d4,d2
	move.w	#183,d3
.draw
	moveq	#0,d4
	addq.w	#1,d1				; one line shorter for the fill
	sub.w	d1,d3
	blt.w	.next
	roxl.b	#1,d4
	sub.w	d0,d2
	bge.s	.l1
	neg.w	d2
.l1
	roxl.b	#1,d4
	move.w	d3,d6
	sub.w	d2,d6
	bge.s	.l2
	exg	d2,d3
.l2
	roxl.b	#1,d4
	move.b	0(a5,d4.w),d4
	add.w	d2,d2
	mulu.w	#176,d1
	move.w	d0,d6
	lsr.w	#3,d6
	add.w	d1,d6
	lea	0(a1,d6.w),a4
	andi.w	#$f,d0
	ror.w	#4,d0
	ori.w	#$b5a,d0
.wblit
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit
	move.w	d2,BLTBMOD(a6)
	sub.w	d3,d2
	bge.s	.l3
	ori.b	#$40,d4
.l3
	move.w	d2,BLTAPTL(a6)
	sub.w	d3,d2
	move.w	d2,BLTAMOD(a6)
	move.w	d0,BLTCON0(a6)
	move.w	d4,BLTCON1(a6)
	move.l	a4,BLTCPT(a6)
	move.l	a4,BLTDPT(a6)
	lsl.w	#6,d3
	addi.w	#66,d3
	move.w	d3,BLTSIZE(a6)
.next
	dbf	d7,.edge
; now the marks from the right side: run down the lines and set the last pixel as
; long as we are inside of something
	lea	HogerMark(pc),a2
	move.l	Ritas(pc),a3
	lea	$44eb(a3),a3			; line 100, last byte of plane 1
	moveq	#0,d0
	move.w	#84,d7
.mark
	tst.b	(a2)+
	beq.s	.same
	not.b	-1(a2)
	eori.b	#1,d0
.same
	eor.b	d0,(a3)
	lea	$b0(a3),a3
	dbf	d7,.mark
	move.l	Ritas(pc),a1
	add.w	#$7eaa,a1			; last word of line 183
	bsr.w	WaitBlit
	move.l	a1,BLTAPT(a6)
	move.l	a1,BLTDPT(a6)
	move.w	#$84,BLTAMOD(a6)
	move.w	#$84,BLTDMOD(a6)
	move.l	#$9f00012,BLTCON0(a6)		; A->D, exclusive fill, backwards
	move.w	#$1516,BLTSIZE(a6)		; 84 lines
; the ground gets darker far away: 15 lines in the copperlist with a fixed distance,
; the height of the camera says where they are on the screen
	move.w	KamY(pc),d0
	cmp.w	GammalHojd(pc),d0
	beq.s	.done				; same height as the last frame
	move.w	d0,GammalHojd
	neg.w	d0
	lea	CopMark(pc),a0
	lea	MarkCols(pc),a1
	move.w	#$600,d2			; the most far one
	move.w	#14,d7
.ground
	move.w	d0,d3
	move.w	d2,d4
	addi.w	#400,d4
	beq.s	.skip
	move.w	d0,d1				; y = height * 400 / z
	muls.w	#400,d1
	divs.w	d4,d1
	addi.w	#171,d1
	move.w	(a1)+,6(a0)			; colour 0, 1 and 2
	move.w	(a1)+,$a(a0)
	move.w	(a1)+,$e(a0)
	cmp.w	#255,d1				; under the screen ?
	ble.s	.ok
	move.w	#0,6(a0)			; then black
	move.w	#0,$a(a0)
	move.w	#0,$e(a0)
	move.w	#255,d1
.ok
	move.b	d1,(a0)
.skip
	subi.w	#120,d2
	lea	$10(a0),a0
	dbf	d7,.ground
.done
	rts

	include	"part3/mark.s"

*============================================================================
* All the objects.
*
* First look which of them can be seen, and sort them by distance with the good old
* bubble. The ones far away are drawn first.
*============================================================================
Objekt:
	lea	ObjektTab(pc),a1
	lea	SortTab(pc),a3
	lea	SinTab15(pc),a4
	lea	$b4(a4),a5
	move.w	Vinkel(pc),d1
	addi.w	#90,d1
	bsr.w	Vinklar
	add.w	d1,d1
	lea	SinCos(pc),a0
	move.w	0(a5,d1.w),(a0)
	move.w	0(a4,d1.w),2(a0)
	movem.w	KamX(pc),a4-a5
	moveq	#-1,d5				; number of objects -1
	move.w	KamZ(pc),d6
	move.w	#19,d7				; 20 objects
.find
	move.l	(a1)+,a2
	movem.w	0(a2),d0-d2
	sub.w	a4,d0
	sub.w	a5,d1
	sub.w	d6,d2
	move.w	(a0),d3
	muls.w	d2,d3
	move.w	2(a0),d4
	muls.w	d0,d4
	sub.l	d4,d3
	add.l	d3,d3
	swap	d3
	muls.w	2(a0),d2
	muls.w	(a0),d0
	add.l	d0,d2
	add.l	d2,d2
	swap	d2
	move.w	d3,d0
	cmp.w	#$4fb,d2			; too far away ?
	bge.s	.hidden
	cmp.w	#-270,d2			; behind us ?
	ble.s	.hidden
	addi.w	#400,d2
	muls.w	#400,d0
	muls.w	#400,d1
	divs.w	d2,d0
	divs.w	d2,d1
	cmp.w	#$fe78,d0			; to the left ?
	blt.s	.hidden
	cmp.w	#216,d0				; to the right ?
	bgt.s	.hidden
	cmp.w	#-102,d1
	blt.s	.hidden
	cmp.w	#170,d1
	bgt.s	.hidden
	subi.w	#400,d2
	addq.w	#1,d5
	move.l	a2,(a3)+			; address and distance
	move.w	d2,(a3)+
.hidden
	dbf	d7,.find
	move.w	d5,d6
	blt.w	.skip				; nothing at all
	beq.s	.draw				; only one, nothing to sort
	subq.w	#1,d5
	subq.w	#1,d6
.sort
	lea	SortTab(pc),a0
	move.w	d5,d7
.bubble
	move.w	4(a0),d0
	addq.w	#6,a0
	cmp.w	4(a0),d0
	bge.s	.ok
	move.l	-6(a0),d1			; swap
	move.w	-2(a0),d2
	move.l	(a0),-6(a0)
	move.w	4(a0),-2(a0)
	move.l	d1,(a0)
	move.w	d2,4(a0)
.ok
	dbf	d7,.bubble
	dbf	d6,.sort
	addq.w	#1,d5
.draw
	lea	SortTab(pc),a1
.object
	move.l	(a1),a0
	movem.l	d5/a1,-(sp)
; turn the points and make perspective
	move.l	$18(a0),a1
	lea	Punkter(pc),a2
	move.w	Vinkel(pc),d1
	addi.w	#90,d1
	bsr.w	Vinklar
	lea	SinTab15(pc),a4
	lea	$b4(a4),a5
	add.w	d1,d1
	lea	SinCos(pc),a3
	move.w	0(a5,d1.w),(a3)
	move.w	0(a4,d1.w),2(a3)
	movem.w	0(a0),a4-a5
	move.w	4(a0),d6
	sub.w	KamX(pc),a4
	sub.w	KamY(pc),a5
	sub.w	KamZ(pc),d6
	move.w	$1c(a0),d7
	subq.w	#1,d7
.point
	movem.w	(a1)+,d0-d2
	add.w	a4,d0
	add.w	a5,d1
	add.w	d6,d2
	move.w	(a3),d3
	muls.w	d2,d3
	move.w	2(a3),d4
	muls.w	d0,d4
	sub.l	d4,d3
	add.l	d3,d3
	swap	d3
	muls.w	2(a3),d2
	muls.w	(a3),d0
	add.l	d0,d2
	add.l	d2,d2
	swap	d2
	move.w	d3,d0
	move.w	d2,4(a2)			; z is used by the sorting of the surfaces
	addi.w	#400,d2
	ble.s	.behind				; behind the eye
	muls.w	#400,d0
	muls.w	#400,d1
	divs.w	d2,d0
	divs.w	d2,d1
	addi.w	#176,d0				; middle: 176, 100
	addi.w	#100,d1
	movem.w	d0-d1,(a2)
.behind
	addq.w	#8,a2
	dbf	d7,.point
	bsr.w	RitaObjekt
	movem.l	(sp)+,d5/a1
	addq.w	#6,a1
	dbf	d5,.object
.skip
	rts

	include	"part3/lists.s"

*----------------------------------------------------------------------------
* Draw one object that turns around itself, with the angles at +6 in the object. All
* objects have three words for this but nobody calls it.
*----------------------------------------------------------------------------
RitaVriden:
	move.l	$18(a0),a1
	lea	Punkter(pc),a2
	movem.w	6(a0),d0-d2			; own angles
	bsr.w	Vinklar
	movem.w	d0-d2,6(a0)
	movem.w	(a0),d3-d5			; position
	move.w	$1c(a0),d7
	move.l	a0,-(sp)
	bsr.w	RoteraPersp
	move.l	(sp)+,a0
	bsr.w	RitaObjekt
	rts

*============================================================================
* Draw one object.	a0 = the object, points are in Punkter
*
* Make one list of everything in it with the average distance: surfaces (n), balls
* ($100+n) and lines ($200+n). Sort it and draw from behind.
*============================================================================
RitaObjekt:
	lea	YtSort(pc),a1
	move.l	$c(a0),a3
	lea	Punkter(pc),a5
	clr.w	d4
	clr.w	d6
.ytor
	cmpi.w	#$7530,(a3)
	beq.w	.linjer
	lea	(a3),a4
	clr.w	d1
	clr.w	d7
	move.b	(a4)+,d0			; point numbers, a negative one = the colour
	blt.s	.vis
.sum
	ext.w	d0
	lsl.w	#3,d0
	add.w	4(a5,d0.w),d1			; add up the z
	addq.w	#1,d7
	move.b	(a4)+,d0
	bge.s	.sum
.vis
	btst.b	#0,$f(a3)
	beq.s	.add				; is seen from both sides
; which way does it turn ? then we see the back of it
	move.b	(a3),d0
	ext.w	d0
	lsl.w	#3,d0
	movem.w	0(a5,d0.w),d2-d3
	move.b	1(a3),d0
	ext.w	d0
	lsl.w	#3,d0
	movem.w	d4/d7,-(sp)
	movem.w	0(a5,d0.w),d4-d5
	sub.w	d2,d4
	sub.w	d3,d5
	move.b	2(a3),d7
	ext.w	d7
	lsl.w	#3,d7
	movem.w	0(a5,d7.w),d2-d3
	sub.w	0(a5,d0.w),d2
	sub.w	2(a5,d0.w),d3
	muls.w	d4,d3
	muls.w	d5,d2
	movem.w	(sp)+,d4/d7
	sub.l	d2,d3
	bge.s	.nasta
.add
	ext.l	d1
	divs.w	d7,d1				; average z
	move.w	d1,(a1)+
	move.w	d6,(a1)+
	addq.w	#1,d4
.nasta
	addq.w	#1,d6
	lea	$10(a3),a3
	bra.s	.ytor
.linjer
	move.l	$14(a0),a3
	move.w	#$200,d6
.linje
	cmpi.w	#$7530,(a3)
	beq.s	.bollar
	move.b	(a3)+,d0
	ext.w	d0
	lsl.w	#3,d0
	move.w	4(a5,d0.w),d1
	move.b	(a3)+,d0
	ext.w	d0
	lsl.w	#3,d0
	add.w	4(a5,d0.w),d1
	asr.w	#1,d1
	move.w	d1,(a1)+
	move.w	d6,(a1)+
	addq.b	#1,d6
	addq.w	#1,d4
	addq.l	#2,a3
	bra.s	.linje
.bollar
	move.l	$10(a0),a3
	move.w	#$100,d6
.boll
	cmpi.w	#$7530,(a3)+
	beq.s	.sort
	move.b	-1(a3),d0
	ext.w	d0
	lsl.w	#3,d0
	move.w	4(a5,d0.w),(a1)+
	move.w	d6,(a1)+
	addq.b	#1,d6
	addq.w	#1,d4
	bra.s	.boll
.sort
	subq.w	#2,d4
	blt.s	.draw
.again
	lea	YtSort(pc),a1
	move.w	d4,d7
	move.w	#-1,d6				; d6 = anything swapped ?
.bubble
	move.w	(a1),d1
	addq.l	#4,a1
	cmp.w	(a1),d1
	bge.s	.right
	move.l	(a1),d0
	move.l	-4(a1),(a1)
	move.l	d0,-4(a1)
	clr.w	d6
.right
	dbf	d7,.bubble
	tst.w	d6
	beq.s	.again
.draw
	move.l	Ritas(pc),a1
	lea	YtSort(pc),a5
	addq.w	#1,d4
	blt.s	.done
	move.w	d4,d7
	move.w	#$8400,DMACON(a6)		; blitter nasty on, we are in a hurry
.loop
	move.w	2(a5),d0
	btst.l	#9,d0
	beq.s	.noline
	bsr.w	RitaLinje
	bra.s	.next
.noline
	btst.l	#8,d0
	beq.s	.surface
	bsr.w	RitaBoll
	bra.s	.next
.surface
	movem.l	d7/a5,-(sp)
	bsr.s	FyllYta
	movem.l	(sp)+,d7/a5
.next
	addq.l	#4,a5
	dbf	d7,.loop
.done
	move.w	#$400,DMACON(a6)		; disable BLITHOG
	rts

*============================================================================
* Fill a surface.	d0 = number	a0 = object	a1 = screen
*
* It is drawn in a buffer of 560*500 pixels, so big that no line has to be cut (the
* objects have all their points on that). Then only the part inside the
* screen is copied to the planes that have a 1 in the colour.
*============================================================================
FyllYta:
	lea	Punkter(pc),a3
	move.l	$c(a0),a4
	asl.w	#4,d0
	lea	0(a4,d0.w),a4
; if bit 1 of the flags is set the colour is or:ed, the planes with 0 are left alone
	clr.w	Genomskin
	btst.b	#1,$f(a4)
	beq.s	.solid
	not.w	Genomskin
.solid
	lea	YtaPkt(pc),a5
	move.b	(a4),d0
	ext.w	d0
	lsl.w	#3,d0
	movem.w	0(a3,d0.w),d4-d5
	move.w	d4,d6
	move.w	d5,d7
	move.b	(a4)+,d0
.point
	ext.w	d0
	lsl.w	#3,d0
; box around it
	movem.w	0(a3,d0.w),d0-d1
	cmp.w	d0,d6
	ble.s	.b1
	move.w	d0,d6
.b1
	cmp.w	d0,d4
	bge.s	.b2
	move.w	d0,d4
.b2
	cmp.w	d1,d7
	ble.s	.b3
	move.w	d1,d7
.b3
	cmp.w	d1,d5
	bge.s	.b4
	move.w	d1,d5
.b4
	move.w	d0,(a5)+
	move.w	d1,(a5)+
	move.b	(a4)+,d0
	bge.s	.point
; outside of the screen ?
	cmp.w	#0,d4
	blt.w	.outside
	cmp.w	#$15f,d6
	bgt.w	.outside
	cmp.w	#0,d5
	blt.w	.outside
	cmp.w	#183,d7
	bgt.w	.outside
	move.l	YtaPkt(pc),(a5)+		; first point again, and the end mark
	move.w	#$7530,(a5)
	neg.b	d0				; the colour
	andi.w	#$fff0,d6			; whole words
	sub.w	d6,d4
	sub.w	d7,d5
	move.w	d0,-(sp)
	movem.w	d4-d5,-(sp)
	bsr.w	WaitBlit
	move.w	#$46,BLTCMOD(a6)
	move.w	#$46,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	lea	PolyBuf,a2
	lea	YtaPkt(pc),a3
.line
	movem.w	(a3),d0-d3
	addq.l	#4,a3
	sub.w	d6,d0
	sub.w	d7,d1
	sub.w	d6,d2
	sub.w	d7,d3
	cmp.w	d1,d3
	beq.w	.next
	bhi.s	.down
	exg	d0,d2
	exg	d1,d3
.down
	addq.w	#1,d1
	sub.w	d1,d3
	sub.w	d0,d2
	bpl.s	.right				; to the right ?
	neg.w	d2
	move.w	#11,a4
	cmp.w	d3,d2
	bcs.s	.octant
	move.w	#23,a4
	exg	d2,d3
	bra.s	.octant
.right
	move.w	#3,a4
	cmp.w	d3,d2
	bcs.s	.octant
	move.w	#19,a4
	exg	d2,d3
.octant
	add.w	d2,d2
	move.w	d2,d5
	sub.w	d3,d5
	cmp.w	d2,d3
	bcs.s	.sign
	add.w	#64,a4
.sign
	mulu.w	#70,d1				; y * 70
	lea	0(a2,d1.w),a5
	move.w	d0,d1
	lsr.w	#4,d1
	add.w	d1,d1
	lea	0(a5,d1.w),a5
	andi.w	#$f,d0
	ror.w	#4,d0
	ori.w	#$b5a,d0
.wblit
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit
	move.l	a5,BLTCPT(a6)
	move.l	a5,BLTDPT(a6)
	move.w	d5,BLTAPTL(a6)
	sub.w	d3,d5
	move.w	d5,BLTAMOD(a6)
	move.w	d2,BLTBMOD(a6)
	move.w	a4,BLTCON1(a6)
	move.w	d0,BLTCON0(a6)
	lsl.w	#6,d3
	addi.w	#66,d3
	move.w	d3,BLTSIZE(a6)
.next
	cmpi.w	#$7530,4(a3)
	bne.w	.line
; fill it
	movem.w	(sp)+,d2-d3/d5
	move.w	d3,d1
	addq.w	#1,d1
	lsl.w	#6,d1
	mulu.w	#70,d3
	lsr.w	#4,d2
	add.w	d2,d2
	add.w	d2,d3
	addq.w	#2,d2
	move.w	d2,d0
	neg.w	d0
	addi.w	#70,d0
	lsr.w	#1,d2
	add.w	d2,d1
	lea	0(a2,d3.w),a4
	bsr.w	WaitBlit
	move.l	a4,BLTAPT(a6)
	move.l	a4,BLTDPT(a6)
	move.w	d0,BLTAMOD(a6)
	move.w	d0,BLTDMOD(a6)
	move.l	#$9f00012,BLTCON0(a6)		; A->D, exclusive fill, backwards
	move.w	d1,BLTSIZE(a6)
; cut the box with the screen
	movem.w	d0-d1,-(sp)
	cmp.w	#0,d7
	bge.s	.top
	subi.w	#0,d7
	neg.w	d7
	lsr.w	#6,d1
	sub.w	d7,d1
	lsl.w	#6,d1
	add.w	d2,d1
	mulu.w	#70,d7
	lea	0(a2,d7.w),a2
	move.w	#0,d7
.top
	move.w	d1,d4
	lsr.w	#6,d4
	add.w	d7,d4
	subi.w	#184,d4
	ble.s	.bottom
	lsr.w	#6,d1
	sub.w	d4,d1
	lsl.w	#6,d1
	add.w	d2,d1
.bottom
	cmp.w	#0,d6
	bge.s	.left
	subi.w	#0,d6
	neg.w	d6
	lsr.w	#4,d6
	move.w	d1,d4
	andi.w	#$3f,d4
	sub.w	d6,d4
	andi.w	#$ffc0,d1
	add.w	d4,d1
	add.w	d6,d6
	add.w	d6,d0
	lea	0(a2,d6.w),a2
	move.w	#0,d6
.left
	move.w	d1,d4
	andi.w	#$3f,d4
	lsl.w	#4,d4
	add.w	d6,d4
	subi.w	#$15f,d4
	ble.s	.rightok
	lsr.w	#4,d4
	move.w	d1,d3
	andi.w	#$3f,d3
	sub.w	d4,d3
	andi.w	#$ffc0,d1
	add.w	d3,d1
	add.w	d4,d4
	add.w	d4,d0
.rightok
	mulu.w	#176,d7
	lsr.w	#4,d6
	add.w	d6,d6
	add.w	d6,d7
	lea	0(a1,d7.w),a3
	move.w	#$d00,d3			; A and B on
	move.w	#3,d4				; 4 planes
	bsr.w	WaitBlit
	move.w	#0,BLTCON1(a6)
	move.w	d0,BLTBMOD(a6)
	addi.w	#106,d0
	move.w	d0,BLTAMOD(a6)
	move.w	d0,BLTDMOD(a6)
.plane
	move.b	#$fc,d3				; D = A or B
	btst.l	#0,d5
	bne.s	.blit				; this plane has a 1
	tst.w	Genomskin
	bne.s	.noplane
	move.b	#48,d3				; D = A and not B = cut a hole
.blit
	move.w	d3,BLTCON0(a6)
	move.l	a3,BLTDPT(a6)
	move.l	a3,BLTAPT(a6)
	move.l	a2,BLTBPT(a6)
	move.w	d1,BLTSIZE(a6)
.noplane
	lsr.b	#1,d5
	lea	$2c(a3),a3
	bsr.w	WaitBlit
	dbf	d4,.plane
; clear the buffer again. (wrong address if something was cut away, but the box is
; always in the upper left corner)
	move.l	#PolyBuf,BLTDPT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	(sp)+,BLTDMOD(a6)
	move.w	(sp)+,BLTSIZE(a6)
.outside
	rts

	include	"part3/fyllvars.s"

*============================================================================
* Draw a line, in all planes of its colour.	d0 = number of the line
*============================================================================
RitaLinje:
	move.l	$14(a0),a2
	lea	Punkter(pc),a3
	ext.w	d0
	lsl.w	#2,d0
	move.b	0(a2,d0.w),d4
	move.b	1(a2,d0.w),d5
	lea	2(a2,d0.w),a2
	ext.w	d4
	ext.w	d5
	lsl.w	#3,d4
	lsl.w	#3,d5
	movem.w	0(a3,d4.w),d0-d1
	movem.w	0(a3,d5.w),d2-d3
	cmp.w	d1,d3
	bge.s	.down
	exg	d0,d2
	exg	d1,d3
.down
	cmp.w	#$15f,d0
	blt.s	.cutleft
	cmp.w	#$15f,d2
	bgt.w	.outside
.cutleft
	tst.w	d0
	bge.s	.left2
	tst.w	d2
	blt.w	.outside
; left side
	moveq	#0,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d1,d6
	sub.w	d0,d4
	sub.w	d0,d5
	bne.s	.x1
	moveq	#0,d4
	bra.s	.x2
.x1
	muls.w	d6,d4
	divs.w	d5,d4
.x2
	add.w	d1,d4
	moveq	#0,d0
	move.w	d4,d1
.left2
	tst.w	d2
	bge.s	.cutright
	moveq	#0,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d1,d6
	sub.w	d0,d4
	sub.w	d0,d5
	bne.s	.x3
	moveq	#0,d4
	bra.s	.x4
.x3
	muls.w	d6,d4
	divs.w	d5,d4
.x4
	add.w	d1,d4
	moveq	#0,d2
	move.w	d4,d3
.cutright
	cmp.w	#$15f,d0
	blt.s	.right2
	move.w	#$15f,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d1,d6
	sub.w	d0,d4
	sub.w	d0,d5
	bne.s	.x5
	moveq	#0,d4
	bra.s	.x6
.x5
	muls.w	d6,d4
	divs.w	d5,d4
.x6
	add.w	d1,d4
	move.w	#$15f,d0
	move.w	d4,d1
.right2
	cmp.w	#$15f,d2
	blt.s	.cuttop
	move.w	#$15f,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d1,d6
	sub.w	d0,d4
	sub.w	d0,d5
	bne.s	.x7
	moveq	#0,d4
	bra.s	.x8
.x7
	muls.w	d6,d4
	divs.w	d5,d4
.x8
	add.w	d1,d4
	move.w	#$15f,d2
	move.w	d4,d3
.cuttop
	tst.w	d3
	blt.w	.outside
	cmp.w	#183,d1
	bgt.w	.outside
	tst.w	d1
	bge.s	.cutbottom
	moveq	#0,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d0,d5
	sub.w	d1,d4
	sub.w	d1,d6
	bne.s	.y1
	moveq	#0,d4
	bra.s	.y2
.y1
	muls.w	d5,d4
	divs.w	d6,d4
.y2
	add.w	d0,d4
	move.w	d4,d0
	moveq	#0,d1
.cutbottom
	cmp.w	#183,d3
	blt.s	.draw
	move.w	#183,d4
	move.w	d2,d5
	move.w	d3,d6
	sub.w	d0,d5
	sub.w	d1,d4
	sub.w	d1,d6
	bne.s	.y3
	moveq	#0,d4
	bra.s	.y4
.y3
	muls.w	d5,d4
	divs.w	d6,d4
.y4
	add.w	d0,d4
	move.w	d4,d2
	move.w	#183,d3
.draw
	lea	Octant(pc),a4
	moveq	#0,d4
	sub.w	d1,d3
	roxl.b	#1,d4
	sub.w	d0,d2
	bge.s	.l1
	neg.w	d2
.l1
	roxl.b	#1,d4
	move.w	d3,d6
	sub.w	d2,d6
	bge.s	.l2
	exg	d2,d3
.l2
	roxl.b	#1,d4
	move.b	0(a4,d4.w),d4
	eori.b	#2,d4				; the table is for filling, i want whole lines here
	add.w	d2,d2
	mulu.w	#176,d1
	move.w	d0,d6
	lsr.w	#3,d6
	add.w	d1,d6
	lea	0(a1,d6.w),a4
	andi.w	#$f,d0
	ror.w	#4,d0
	ori.w	#$b5a,d0
.wblit
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit
	move.w	#$b0,BLTCMOD(a6)
	move.w	#$b0,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	move.w	d2,BLTBMOD(a6)
	sub.w	d3,d2
	bge.s	.l3
	ori.b	#$40,d4
.l3
	move.w	d2,d5
	sub.w	d3,d2
	lsl.w	#6,d3
	addi.w	#66,d3
	move.w	d2,BLTAMOD(a6)
	move.b	(a2),d6
	move.w	#3,d2
.plane
	btst.b	#6,DMACONR(a6)
	bne.s	.plane
	move.b	#$fa,d0				; or
	btst.l	#0,d6
	bne.s	.set
	move.b	#10,d0				; and not
.set
	move.w	d5,BLTAPTL(a6)
	move.w	d0,BLTCON0(a6)
	move.w	d4,BLTCON1(a6)
	move.l	a4,BLTCPT(a6)
	move.l	a4,BLTDPT(a6)
	move.w	d3,BLTSIZE(a6)
	lea	$2c(a4),a4
	lsr.b	#1,d6
	dbf	d2,.plane
.outside
	rts

*============================================================================
* Draw a ball: 16*16 pixels, 8 different sizes. The picture comes first and
* the masks are 2k behind it.		d0 = number of the ball
*============================================================================
RitaBoll:
	move.l	$10(a0),a2
	lea	Punkter(pc),a3
	lea	BollBild,a4			; the picture
	ext.w	d0
	add.w	d0,d0
	move.b	0(a2,d0.w),d1
	ext.w	d1
	ext.l	d1
	lsl.l	#8,d1				; kind of ball * 4096. (there is only one)
	lsl.l	#4,d1
	lea	0(a4,d1.w),a4
	move.b	1(a2,d0.w),d3
	ext.w	d3
	lsl.w	#3,d3
	movem.w	0(a3,d3.w),d0-d2
	cmp.w	#-8,d1
	ble.w	.outside
	cmp.w	#191,d1
	bgt.s	.outside
	cmp.w	#8,d0
	ble.w	.outside
	cmp.w	#$158,d0
	bgt.s	.outside
	addi.w	#270,d2				; how far away gives the size
	blt.s	.big
	cmp.w	#$400,d2
	blt.s	.size
	move.w	#$3ff,d2
.size
	lsr.w	#7,d2
	lsl.w	#2,d2
	lea	0(a4,d2.w),a4
.big
	lea	$800(a4),a3			; mask
	subq.w	#8,d0
	subq.w	#8,d1
	move.b	d0,d2
	mulu.w	#176,d1
	lsr.w	#3,d0
	add.w	d0,d1
	lea	0(a1,d1.w),a2
	andi.w	#$f,d2
	ror.w	#4,d2
	move.w	d2,d3
	ori.w	#$fca,d3
.wblit
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit
	move.l	#$28001c,BLTCMOD(a6)
	move.l	#$1c0028,BLTAMOD(a6)
	move.l	a4,BLTBPT(a6)
	move.l	a2,BLTCPT(a6)
	move.l	a3,BLTAPT(a6)
	move.l	a2,BLTDPT(a6)
	move.w	d3,BLTCON0(a6)
	move.w	d2,BLTCON1(a6)
	move.w	#$1002,BLTSIZE(a6)		; 4 planes * 16 lines, 2 words
.outside
	rts

*----------------------------------------------------------------------------
* Keep the three angles d0,d1,d2 between 0 and 359.
*----------------------------------------------------------------------------
Vinklar:
	tst.w	d0
	bge.s	.skip
	addi.w	#360,d0
.skip
	cmp.w	#360,d0
	ble.s	.skip2
	subi.w	#360,d0
.skip2
	tst.w	d1
	bge.s	.skip3
	addi.w	#360,d1
.skip3
	cmp.w	#360,d1
	ble.s	.skip4
	subi.w	#360,d1
.skip4
	tst.w	d2
	bge.s	.skip5
	addi.w	#360,d2
.skip5
	cmp.w	#360,d2
	ble.s	.skip6
	subi.w	#360,d2
.skip6
	rts

*----------------------------------------------------------------------------
* Turn d7 points around the angles d0-d2, move them to d3-d5 and make perspective.
* Used by RitaVriden, so this one is also dead.
*----------------------------------------------------------------------------
RoteraPersp:
	movem.w	d3-d5,-(sp)
	lea	SinTab15(pc),a4
	lea	$b4(a4),a5
	add.w	d0,d0
	add.w	d1,d1
	add.w	d2,d2
	lea	SinCos(pc),a0
	move.w	0(a5,d0.w),(a0)
	move.w	0(a4,d0.w),2(a0)
	move.w	0(a5,d1.w),4(a0)
	move.w	0(a4,d1.w),6(a0)
	move.w	0(a5,d2.w),8(a0)
	move.w	0(a4,d2.w),$a(a0)
	lea	Matris1(pc),a3
	bsr.w	RotMatris
	movem.w	(sp)+,a4-a6
	move.w	#400,d6
	subq.w	#1,d7
.point
	movem.w	(a1),d0-d2
	muls.w	(a3),d0
	muls.w	2(a3),d1
	muls.w	4(a3),d2
	add.l	d2,d1
	add.l	d1,d0
	add.l	d0,d0
	swap	d0
	movem.w	(a1),d1-d3
	muls.w	6(a3),d1
	muls.w	8(a3),d2
	muls.w	$a(a3),d3
	add.l	d3,d2
	add.l	d2,d1
	add.l	d1,d1
	swap	d1
	movem.w	(a1)+,d2-d4
	muls.w	$c(a3),d2
	muls.w	$e(a3),d3
	muls.w	$10(a3),d4
	add.l	d4,d3
	add.l	d3,d2
	add.l	d2,d2
	swap	d2
	add.w	a4,d0
	add.w	a5,d1
	add.w	a6,d2
	move.w	d2,4(a2)
	add.w	d6,d2
	beq.s	.noper
	muls.w	d6,d0
	muls.w	d6,d1
	divs.w	d2,d0
	divs.w	d2,d1
.noper
	addi.w	#176,d0
	addi.w	#100,d1
	movem.w	d0-d1,(a2)
	addq.w	#8,a2
	dbf	d7,.point
	lea	CUSTOM,a6
	rts

	include	"part3/matris1.s"

*----------------------------------------------------------------------------
* Turn d7 points around the angles d0,d1,d2. a1 = from, a2 = to.
*----------------------------------------------------------------------------
RoteraPkt:
	lea	SinTab15(pc),a4
	lea	$b4(a4),a5
	add.w	d0,d0
	add.w	d1,d1
	add.w	d2,d2
	lea	SinCos(pc),a0
	move.w	0(a5,d0.w),(a0)
	move.w	0(a4,d0.w),2(a0)
	move.w	0(a5,d1.w),4(a0)
	move.w	0(a4,d1.w),6(a0)
	move.w	0(a5,d2.w),8(a0)
	move.w	0(a4,d2.w),$a(a0)
	lea	Matris2(pc),a3
	bsr.w	RotMatris
	move.w	#400,d6
	subq.w	#1,d7
.point
	movem.w	(a1),d0-d2
	muls.w	(a3),d0
	muls.w	2(a3),d1
	muls.w	4(a3),d2
	add.l	d2,d1
	add.l	d1,d0
	add.l	d0,d0
	swap	d0
	movem.w	(a1),d1-d3
	muls.w	6(a3),d1
	muls.w	8(a3),d2
	muls.w	$a(a3),d3
	add.l	d3,d2
	add.l	d2,d1
	add.l	d1,d1
	swap	d1
	movem.w	(a1)+,d2-d4
	muls.w	$c(a3),d2
	muls.w	$e(a3),d3
	muls.w	$10(a3),d4
	add.l	d4,d3
	add.l	d3,d2
	add.l	d2,d2
	swap	d2
	movem.w	d0-d2,(a2)
	addq.w	#6,a2
	dbf	d7,.point
	rts

	include	"part3/matris2.s"

*----------------------------------------------------------------------------
* Make the 3*3 matrix (a3) out of the sin and cos in a0.
*----------------------------------------------------------------------------
RotMatris:
	move.w	2(a0),$e(a3)
	neg.w	2(a0)
	move.w	4(a0),(a3)
	clr.w	2(a3)
	move.w	(a0),8(a3)
	move.w	6(a0),d0
	muls.w	2(a0),d0
	add.l	d0,d0
	swap	d0
	move.w	d0,6(a3)
	move.w	6(a0),d0
	muls.w	(a0),d0
	add.l	d0,d0
	swap	d0
	move.w	d0,$c(a3)
	move.w	6(a0),d0
	neg.w	d0
	move.w	d0,4(a3)
	move.w	4(a0),d0
	muls.w	2(a0),d0
	add.l	d0,d0
	swap	d0
	move.w	d0,$a(a3)
	move.w	4(a0),d0
	muls.w	(a0),d0
	add.l	d0,d0
	swap	d0
	move.w	d0,$10(a3)
; around z too
	move.w	8(a0),d0
	muls.w	4(a0),d0
	add.l	d0,d0
	swap	d0
	move.w	d0,(a3)
	move.w	$a(a0),d0
	muls.w	4(a0),d0
	add.l	d0,d0
	swap	d0
	neg.w	d0
	move.w	d0,2(a3)
	move.w	8(a0),d0
	muls.w	6(a3),d0
	add.l	d0,d0
	swap	d0
	move.w	$a(a0),d1
	muls.w	(a0),d1
	add.l	d1,d1
	swap	d1
	add.w	d1,d0
	move.w	8(a0),d2
	muls.w	(a0),d2
	add.l	d2,d2
	swap	d2
	move.w	$a(a0),d3
	muls.w	6(a3),d3
	add.l	d3,d3
	swap	d3
	sub.w	d3,d2
	move.w	d0,6(a3)
	move.w	d2,8(a3)
	move.w	8(a0),d0
	muls.w	$c(a3),d0
	add.l	d0,d0
	swap	d0
	move.w	$a(a0),d1
	muls.w	$e(a3),d1
	add.l	d1,d1
	swap	d1
	add.w	d1,d0
	move.w	8(a0),d2
	muls.w	$e(a3),d2
	add.l	d2,d2
	swap	d2
	move.w	$a(a0),d3
	muls.w	$c(a3),d3
	add.l	d3,d3
	swap	d3
	sub.w	d3,d2
	move.w	d0,$c(a3)
	move.w	d2,$e(a3)
	rts

*----------------------------------------------------------------------------
* Glömt kvar! Fly around with the joystick. a0 = a camera (x, z, y and the angles).
* Must have been great fun to make the roads with this.
*----------------------------------------------------------------------------
JoyFlyg:
	btst.b	#10,POTGOR(a6)			; right mouse button = up (or down)
	bne.s	.joy
	addq.w	#1,4(a0)
.joy
	bsr.s	Joystick
	clr.w	d1
	clr.w	d2
	btst.l	#0,d0
	beq.s	.j1
	move.w	#2,d1
.j1
	btst.l	#1,d0
	beq.s	.j2
	move.w	#-2,d1
.j2
	btst.l	#2,d0
	beq.s	.j3
	move.w	#2,d2
.j3
	btst.l	#3,d0
	beq.s	.j4
	move.w	#-2,d2
.j4
	btst.l	#4,d0
	beq.s	.turn
	add.w	d1,d1				; with fire: move
	add.w	d2,d2
	add.w	d1,(a0)
	add.w	d2,2(a0)
	rts
.turn
	add.w	d1,6(a0)
	add.w	d2,8(a0)
	rts

*----------------------------------------------------------------------------
* joystick -> d0, bits as in the other parts
*----------------------------------------------------------------------------
Joystick:
	clr.w	d0
	move.w	JOY1DAT(a6),d1
	btst.b	#7,CIAAPRA
	bne.s	.j1
	bset.l	#4,d0
.j1
	btst.l	#1,d1
	beq.s	.j2
	bset.l	#0,d0
.j2
	btst.l	#9,d1
	beq.s	.j3
	bset.l	#1,d0
.j3
	move.w	d1,d2
	lsr.w	#1,d2
	eor.w	d2,d1
	btst.l	#0,d1
	beq.s	.j4
	bset.l	#2,d0
.j4
	btst.l	#8,d1
	beq.s	.j5
	bset.l	#3,d0
.j5
	rts

WaitBlit:
	btst.b	#6,DMACONR(a6)
	bne.s	WaitBlit
	rts

SattFarger:
	lea	CopCols+2(pc),a5
	move.w	#15,d7
.loop
	move.w	(a1)+,(a5)
	addq.l	#4,a5
	dbf	d7,.loop
	rts

*----------------------------------------------------------------------------
* Wait d0 frames. Not used here.
*----------------------------------------------------------------------------
WaitFrames:
	move.l	d1,-(sp)
.wait
	move.l	CUSTOM+VPOSR,d1
	andi.l	#$1ff00,d1
	cmp.l	#$10100,d1
	bne.s	.wait
.next
	move.l	CUSTOM+VPOSR,d1
	andi.l	#$1ff00,d1
	cmp.l	#$10200,d1
	bne.s	.next
	subq.w	#1,d0
	bgt.s	.wait
	move.l	(sp)+,d1
	rts

*----------------------------------------------------------------------------
* Fade colours: every nibble * d5 / 16
*
* a1 = colours   a2 = copperlist (COLORxx,value)
* d5 = light 0-16   d6 = bytes to the next colour   d7 = number of colours
*----------------------------------------------------------------------------
Fade:
; (not used)
	movem.l	d0-d7,-(sp)
	subq.w	#1,d7
.col
	move.w	(a1)+,d0
	moveq	#0,d2
	moveq	#2,d4				; red, green, blue
	move.w	#$f00,d3			; mask, goes down one nibble each time
.rgb
	move.w	d0,d1
	and.w	d3,d1
	mulu.w	d5,d1
	lsr.w	#4,d1
	and.w	d3,d1
	or.w	d1,d2
	lsr.w	#4,d3
	dbf	d4,.rgb
	move.w	d2,2(a2)			; tillbaka i copperlistan
	lea	0(a2,d6.w),a2
	dbf	d7,.col
	movem.l	(sp)+,d0-d7
	rts

*----------------------------------------------------------------------------
* One step from the colours in the copperlist towards the new ones. Call it 16
* times and you are there, no matter what was there before.
*
* a1 = new colours   a2 = copperlist   d7 = number of colours
*----------------------------------------------------------------------------
FadaTill:
	move.w	(a1)+,d0
	move.w	2(a2),d1
	move.w	d0,d2
	move.w	d1,d3
	andi.w	#$f,d2				; blue
	andi.w	#$f,d3
	cmp.w	d2,d3
	beq.s	.skip2
	blt.s	.skip
	subq.w	#2,d3				; already right
.skip
	addq.w	#1,d3				; too low
.skip2
	move.w	d0,d2
	move.w	d1,d4
	andi.w	#$f0,d2				; green
	andi.w	#$f0,d4
	lsr.w	#4,d2
	lsr.w	#4,d4
	cmp.w	d2,d4
	beq.s	.skip4
	blt.s	.skip3
	subq.w	#2,d4
.skip3
	addq.w	#1,d4
.skip4
	move.w	d0,d2
	move.w	d1,d5
	andi.w	#$f00,d2			; red
	andi.w	#$f00,d5
	lsr.w	#8,d2
	lsr.w	#8,d5
	cmp.w	d2,d5
	beq.s	.skip6
	blt.s	.skip5
	subq.w	#2,d5
.skip5
	addq.w	#1,d5
.skip6
	asl.w	#4,d4				; sätt ihop det igen
	asl.w	#8,d5
	add.w	d3,d4
	add.w	d4,d5
	move.w	d5,2(a2)
	addq.l	#4,a2
	subq.w	#1,d7
	bgt.s	FadaTill
	rts

*----------------------------------------------------------------------------
* Fade by adding 1 to a whole colour. An early try, it looks horrible: it steps through
* all colours on the way. Not used.
*----------------------------------------------------------------------------
FadaFult:
	move.w	(a2)+,d0
	move.w	(a3)+,d1
	cmp.w	d0,d1
	beq.s	.a2
	bgt.s	.a1
	subq.w	#2,-2(a2)
.a1
	addq.w	#1,-2(a2)
.a2
	move.w	(a2)+,d0
	move.w	(a3)+,d1
	cmp.w	d0,d1
	beq.s	.a4
	bgt.s	.a3
	subq.w	#2,-2(a2)
.a3
	addq.w	#1,-2(a2)
.a4
	move.w	(a2)+,d0
	move.w	(a3)+,d1
	cmp.w	d0,d1
	beq.s	.a6
	bgt.s	.a5
	subq.w	#2,-2(a2)
.a5
	addq.w	#1,-2(a2)
.a6
	dbf	d7,FadaFult
	rts

*----------------------------------------------------------------------------
* Swap the two screens and wait for the vbl. The first 16 lines are not shown.
*----------------------------------------------------------------------------
BytSkarm:
	move.l	Ritas(pc),d0
	move.l	Visas(pc),Ritas
	move.l	d0,Visas
	addi.l	#$b00,d0
	lea	CopPlanes(pc),a1
.wait
	move.l	VPOSR(a6),d1
	andi.l	#$1ff00,d1
	cmp.l	#$13700,d1
	bne.s	.wait
	move.w	d0,6(a1)
	swap	d0
	move.w	d0,2(a1)
	swap	d0
	addi.l	#44,d0
	move.w	d0,$e(a1)
	swap	d0
	move.w	d0,$a(a1)
	swap	d0
	addi.l	#44,d0
	move.w	d0,$16(a1)
	swap	d0
	move.w	d0,$12(a1)
	swap	d0
	addi.l	#44,d0
	move.w	d0,$1e(a1)
	swap	d0
	move.w	d0,$1a(a1)
	rts

*----------------------------------------------------------------------------
* Not used here either.
*----------------------------------------------------------------------------
WaitVBL:
	move.l	VPOSR(a6),d1
	andi.l	#$1ff00,d1
	cmp.l	#$13700,d1
	bne.s	WaitVBL
.past
	move.l	VPOSR(a6),d1
	andi.l	#$1ff00,d1
	cmp.l	#$13700,d1
	beq.s	.past
	rts

RensaSkarm:
	move.l	Ritas(pc),a1
	add.w	#$b00,a1			; 16 lines down
	bsr.w	WaitBlit
	move.l	a1,BLTDPT(a6)
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#$a816,BLTSIZE(a6)		; 168 lines * 4 planes. That is 672 lines of 22 words
	rts

	include	"part3/vars.s"

	include	"part3/objects.s"

	include	"part3/sintab.s"

	include	"part3/copper.s"
BollBild:					; 8 sizes, 4 planes interleaved
	incbin	"gfx/part3_balls_256x16x4.raw"	; 2048 bytes
BollMask:
	incbin	"gfx/part3_ballmask_256x16x4.raw"	; 2048 bytes

	include	"part3/buffers.s"
