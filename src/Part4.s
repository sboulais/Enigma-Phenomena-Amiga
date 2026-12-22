*----------------------------------------------------------------------------
* Part4.s - a lightsourced world
* Part 4: the lightsourced world.
*
* The engine is the one from part 3, but the ground is a chessboard that never ends and the
* surfaces get their colour from a lamp that you carry with you.
*
* Resan		the ride
* Mark		the chessboard
* Objekt	find, sort and turn the objects
* RitaObjekt	light, sort and draw one object
*----------------------------------------------------------------------------

	include	"hardware.i"

SLUT		equ	$07530		; 30000 = end of a list
NARA		equ	-320		; the lines are cut here, in front of the eye

	org	$35500


Start:
	lea	CUSTOM,a6
	move.l	#$ffffffff,BLTAFWM(a6)
	bsr.w	BytSkarm
	move.l	#Copper,COP1LC(a6)		; colours directly in the copperlist
; table for y * 176
	lea	MulTab(pc),a0
	moveq	#0,d0
	move.w	#199,d7
.mul
	move.w	d0,d1
	mulu.w	#176,d1
	move.w	d1,(a0)+
	addq.w	#1,d0
	dbf	d7,.mul
	bsr.w	MarkInit
; polygon buffer and screens. (hm, this is too short, the last screen is not cleared.
; You don't see it, it will be cleared before it is shown)
	lea	PolyBuf(pc),a0
	move.l	#$448e,d7
.clear
	clr.l	(a0)+
	subq.l	#1,d7
	bge.s	.clear
	bsr.w	Resan				; go
	rts

*============================================================================
* THE RIDE
*============================================================================
Resan:
	moveq	#15,d0				; fade in, 16 steps
.in
	move.w	d0,-(sp)
	lea	MarkCols(pc),a1
	lea	MarkFade-2(pc),a2		; (the fade writes at 2(a2))
	moveq	#16,d5				; from 1 to 16
	sub.w	d0,d5
	moveq	#2,d6
	moveq	#30,d7
	bsr.w	SattFarger
	lea	Colours(pc),a1			; the colours of the objects
	lea	CopCols(pc),a2
	moveq	#4,d6
	moveq	#16,d7
	bsr.w	SattFarger
	bsr.w	EnBild
	addq.w	#1,Vinkel			; turn right and lift
	addq.w	#1,KamY
	move.w	(sp)+,d0
	dbf	d0,.in
	moveq	#18,d7				; go on like that a little
.turn
	addq.w	#1,Vinkel
	addq.w	#1,KamY
	bsr.w	EnBild
	dbf	d7,.turn
; it comes down from the sky
	move.w	#61,d7
.down
	addq.w	#4,Flygplan+2
	bsr.w	EnBild
	dbf	d7,.down
; fly after it, 210 frames
	move.w	#209,d7
.fly
	cmp.w	#180,d7				; the first 30 frames: faster and faster
	blt.s	.speed
	addq.w	#1,PlanFart			; the thing
	addq.w	#1,MinFart			; and me
.speed
	cmp.w	#23,d7				; the last 23: brake
	bge.s	.move
	subq.w	#1,MinFart
.move
	move.w	PlanFart(pc),d0
	move.w	MinFart(pc),Fart
	add.w	d0,Flygplan+4
	cmp.w	#180,d7				; when the speed is ok: look around
	bge.s	.look
	lea	SinTab15+180(pc),a0
	move.w	d7,d0				; frame = angle
	add.w	d0,d0
	move.w	0(a0,d0.w),d0
	muls.w	#180,d0				; cos * 180 degrees
	add.l	d0,d0
	swap	d0
	addi.w	#180,d0				; 0-360
	move.w	d0,Titt
.look
	bsr.w	EnBild
	dbf	d7,.fly
; it leaves us
	move.w	#74,d7
.away
	addi.w	#25,Flygplan+4
	bsr.w	EnBild
	dbf	d7,.away
; fade out and down in the ground
	moveq	#15,d0
.out
	move.w	d0,-(sp)
	lea	MarkCols(pc),a1
	lea	MarkFade-2(pc),a2
	move.w	d0,d5
	moveq	#2,d6
	moveq	#30,d7
	bsr.w	SattFarger
	lea	Colours(pc),a1
	lea	CopCols(pc),a2
	moveq	#4,d6
	moveq	#16,d7
	bsr.w	SattFarger
	bsr.w	EnBild
	addq.w	#1,KamY
	move.w	(sp)+,d0
	dbf	d0,.out
	rts

	include	"part4/vars1.s"

*----------------------------------------------------------------------------
* Glömt kvar! The joystick control. Left and right = turn, up and down = height, or
* faster and slower with fire.
*----------------------------------------------------------------------------
JoyFlyg:
	bsr.w	Joystick
	move.w	Vinkel(pc),d0
	btst.l	#0,d3
	beq.s	.j1
	subq.w	#1,d0
.j1
	btst.l	#1,d3
	beq.s	.j2
	addq.w	#1,d0
.j2
	tst.w	d0
	bge.s	.pos
	addi.w	#360,d0
.pos
	cmp.w	#360,d0
	blt.s	.ok
	subi.w	#360,d0
.ok
	move.w	d0,Vinkel
	moveq	#0,d1
	btst.l	#2,d3
	beq.s	.j3
	moveq	#1,d1
.j3
	btst.l	#3,d3
	beq.s	.j4
	moveq	#-1,d1
.j4
	btst.l	#4,d3
	beq.s	.hojd
	sub.w	d1,Fart
	bra.s	.skip
.hojd
	add.w	d1,d1
	sub.w	d1,KamY
.skip
	rts

*----------------------------------------------------------------------------
* One frame: move, and draw everything
*----------------------------------------------------------------------------
EnBild:
	move.w	d7,-(sp)
	lea	SinTab15(pc),a1
	lea	$b4(a1),a2
	move.w	Vinkel(pc),d0
	bsr.w	Vinklar
	move.w	d0,Vinkel
	addi.w	#90,d0				; 0 degrees is along the z axis
	cmp.w	#360,d0
	blt.s	.ok
	subi.w	#360,d0
.ok
	add.w	d0,d0
	move.w	0(a1,d0.w),d1
	move.w	0(a2,d0.w),d0
	muls.w	Fart(pc),d0			; speed * cos
	muls.w	Fart(pc),d1			; speed * sin
	add.l	d0,d0
	add.l	d1,d1
	swap	d0
	swap	d1
	add.w	d0,KamX
	add.w	d1,KamZ
	move.w	d0,StegX			; the ground wants to know this too
	move.w	d1,StegZ
	move.w	Titt(pc),d0			; look to the side
	bsr.w	Vinklar
	add.w	Vinkel(pc),d0
	bsr.w	Vinklar
	move.w	d0,Blick
	bsr.w	Mark
	bsr.w	Objekt
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	rts

*----------------------------------------------------------------------------
* The same without moving. Not used.
*----------------------------------------------------------------------------
StillBild:
	move.w	d7,-(sp)
	move.w	Titt(pc),d0
	bsr.w	Vinklar
	add.w	Vinkel(pc),d0
	bsr.w	Vinklar
	move.w	d0,Blick
	bsr.w	Mark
	bsr.w	Objekt
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	rts

*----------------------------------------------------------------------------
* Make the chessboard: 44 points on the 4 sides of a square with 10*10 squares,
* and 2 lists of lines. Every second square is filled, and the other list has the other
* squares.
*----------------------------------------------------------------------------
MarkInit:
	lea	MarkXYZ(pc),a0
	move.w	#$faa1,d1
	move.w	#$55f,d2
	move.w	d1,d3
	move.w	d2,d4
	move.w	d3,d5
	move.w	d4,d6
	move.w	#10,d7
.points
	move.w	d1,(a0)
	move.w	d5,4(a0)			; the near side
	addi.w	#250,d1
	move.w	d6,$42(a0)			; left side
	move.w	d3,$46(a0)
	addi.w	#250,d3
	move.w	d2,$84(a0)			; far side
	move.w	d6,$88(a0)
	subi.w	#250,d2
	move.w	d5,$c6(a0)			; and the right side
	move.w	d4,$ca(a0)
	subi.w	#250,d4
	addq.l	#6,a0
	dbf	d7,.points
; list 1: around the squares at the edge...
	lea	Rutor1(pc),a0
	moveq	#0,d0
	move.w	#66,d1
	move.w	#132,d2
	move.w	#198,d3
	move.w	#5,d7
.kant1
	move.w	d0,(a0)
	addq.w	#6,d0
	move.w	d0,2(a0)
	move.w	d1,4(a0)
	addq.w	#6,d1
	move.w	d1,6(a0)
	move.w	d2,8(a0)
	addq.w	#6,d2
	move.w	d2,$a(a0)
	move.w	d3,$c(a0)
	addq.w	#6,d3
	cmp.w	#$108,d3
	blt.s	.c1
	moveq	#0,d3
.c1
	move.w	d3,$e(a0)
	addq.w	#6,d0
	addq.w	#6,d1
	addq.w	#6,d2
	addq.w	#6,d3
	lea	$10(a0),a0
	dbf	d7,.kant1
; ...and the lines over the whole board
	moveq	#6,d0
	move.w	#192,d1
	move.w	#72,d2
	move.w	#$102,d3
	move.w	#9,d7
.linje1
	move.w	d0,(a0)+
	addq.w	#6,d0
	move.w	d1,(a0)+
	subq.w	#6,d1
	move.w	d2,(a0)+
	addq.w	#6,d2
	move.w	d3,(a0)+
	subq.w	#6,d3
	dbf	d7,.linje1
; list 2
	lea	Rutor2(pc),a0
	moveq	#6,d0
	move.w	#72,d1
	move.w	#138,d2
	move.w	#204,d3
	move.w	#4,d7
.kant2
	move.w	d0,(a0)
	addq.w	#6,d0
	move.w	d0,2(a0)
	move.w	d1,4(a0)
	addq.w	#6,d1
	move.w	d1,6(a0)
	move.w	d2,8(a0)
	addq.w	#6,d2
	move.w	d2,$a(a0)
	move.w	d3,$c(a0)
	addq.w	#6,d3
	cmp.w	#$108,d3
	blt.s	.c2
	moveq	#0,d3
.c2
	move.w	d3,$e(a0)
	addq.w	#6,d0
	addq.w	#6,d1
	addq.w	#6,d2
	addq.w	#6,d3
	lea	$10(a0),a0
	dbf	d7,.kant2
	moveq	#6,d0
	move.w	#192,d1
	move.w	#72,d2
	move.w	#$102,d3
	move.w	#9,d7
.linje2
	move.w	d0,(a0)+
	addq.w	#6,d0
	move.w	d1,(a0)+
	subq.w	#6,d1
	move.w	d2,(a0)+
	addq.w	#6,d2
	move.w	d3,(a0)+
	subq.w	#6,d3
	dbf	d7,.linje2
	rts

*============================================================================
* The ground.
*
* Like the roads in part 3, but the board only moves up to one square. Then
* it jumps back 250 and we change to the other list, so the colours are right.
*============================================================================
Mark:
	lea	MarkXYZ(pc),a1
	lea	MarkRot(pc),a2
	move.w	Blick(pc),d0
	movem.w	KamY(pc),d1
	neg.w	d1
	move.w	#44,d7
	bsr.w	RoteraMark
; cut and make perspective
	move.l	Lista1(pc),a0
	lea	MarkLinjer(pc),a1
	lea	MarkRot(pc),a2
	move.w	#176,a3
	move.w	#100,a4
	move.w	Antal1(pc),d7
.edge
	movem.w	(a0)+,d2-d3
	movem.w	0(a2,d2.w),d0-d2
	movem.w	0(a2,d3.w),d3-d5
	cmp.w	d2,d5
	bge.s	.near
	exg	d0,d3				; put the far one in d3-d5
	exg	d1,d4
	exg	d2,d5
.near
	cmp.w	#NARA,d2
	bge.s	.proj
	cmp.w	#NARA,d5			; both behind us
	blt.w	.hidden
	sub.w	d3,d0				; cut the line at z = -320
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
	add.w	a3,d0
	add.w	a4,d1
	muls.w	#400,d3
	muls.w	#400,d4
	addi.w	#400,d5
	divs.w	d5,d3
	divs.w	d5,d4
	add.w	a3,d3
	add.w	a4,d4
	move.w	d3,d2
	move.w	d4,d3
	movem.w	d0-d3,(a1)
	addq.w	#8,a1
.hidden
	dbf	d7,.edge
	move.w	#$8001,(a1)			; end mark
; draw with xor in plane 1
	bsr.w	WaitBlit
	move.w	#$b0,BLTCMOD(a6)
	move.w	#$b0,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	move.l	Lista1(pc),a0			; (why ??)
	lea	MarkLinjer(pc),a0
	lea	MarkRot(pc),a1
	move.l	Ritas(pc),a2
	lea	MulTab(pc),a4
	lea	Octant(pc),a5
.draw
	movem.w	(a0)+,d0-d3
	cmp.w	d1,d3
	bge.s	.down
	exg	d0,d2
	exg	d1,d3
.down
	cmp.w	#$15f,d0
	blt.s	.left
	cmp.w	#$15f,d2			; both to the right: nothing
	bgt.w	.next
.left
	tst.w	d0
	bge.s	.left2
	tst.w	d2				; both to the left: nothing
	blt.w	.next
; cut at the left side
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
; cut at the right side, and remember where for the fill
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
	bge.s	.x7
	moveq	#0,d4
.x7
	cmp.w	#184,d4
	blt.s	.x8
	move.w	#184,d4
.x8
	lea	HogerTab(pc),a3
	not.b	0(a3,d4.w)			; an even number of times = nothing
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
	bge.s	.x11
	moveq	#0,d4
.x11
	cmp.w	#184,d4
	blt.s	.x12
	move.w	#184,d4
.x12
	lea	HogerTab(pc),a3
	not.b	0(a3,d4.w)
.top
	tst.w	d3				; above the screen ?
	blt.w	.next
	cmp.w	#184,d1
	bgt.w	.next				; below ?
	tst.w	d1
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
	cmp.w	#184,d3
	blt.s	.line
	move.w	#184,d4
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
	move.w	#184,d3
.line
	moveq	#0,d4
	sub.w	d1,d3				; one line shorter for the fill
	subq.w	#1,d3
	blt.s	.next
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
	add.w	d1,d1
	move.w	0(a4,d1.w),d1			; y * 176 from the table
	move.w	d0,d6
	lsr.w	#3,d6
	add.w	d1,d6
	lea	0(a2,d6.w),a3
	andi.w	#$f,d0
	ror.w	#4,d0
	ori.w	#$b5a,d0
.wait
	btst.b	#6,DMACONR(a6)
	bne.s	.wait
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
	move.l	a3,BLTCPT(a6)
	move.l	a3,BLTDPT(a6)
	lsl.w	#6,d3
	addi.w	#66,d3
	move.w	d3,BLTSIZE(a6)
.next
	cmpi.w	#$8001,(a0)
	bne.w	.draw
; the marks from the right side
	move.l	Ritas(pc),a2
	lea	$2b(a2),a2			; last byte of plane 1
	lea	HogerTab(pc),a3
	moveq	#0,d0
	move.w	#199,d7
.mark
	tst.b	(a3)+
	beq.s	.same
	not.b	-1(a3)
	eori.b	#1,d0
.same
	eor.b	d0,(a2)
	lea	$b0(a2),a2
	dbf	d7,.mark
; fill
	move.l	Ritas(pc),a0
	lea	$7dfa(a0),a0
	move.l	a0,BLTAPT(a6)
	move.l	a0,BLTDPT(a6)
	move.l	#$9f00012,BLTCON0(a6)		; channels AD, D=A
	move.w	#$84,BLTAMOD(a6)
	move.w	#$84,BLTDMOD(a6)
	move.w	#$1516,BLTSIZE(a6)		; 84 lines are enough
; move the board
	lea	MarkXYZ(pc),a0
	movem.w	StegX(pc),d0-d2
	move.w	#43,d7
.move
	sub.w	d0,(a0)+
	add.w	d1,(a0)+
	sub.w	d2,(a0)+
	dbf	d7,.move
; more than one square ? jump back
	move.w	#$faa1,d3
	move.w	#$fb9b,d4
	moveq	#0,d0
	moveq	#0,d2
	lea	MarkXYZ(pc),a0
	cmp.w	(a0),d3
	ble.s	.m1
	move.w	#250,d0
.m1
	cmp.w	(a0),d4
	bge.s	.m2
	move.w	#-250,d0
.m2
	cmp.w	4(a0),d3
	ble.s	.m3
	move.w	#250,d2
.m3
	cmp.w	4(a0),d4
	bge.s	.m4
	move.w	#-250,d2
.m4
	tst.w	d0
	beq.s	.m5
	move.l	Lista2(pc),d1			; change list
	move.l	Lista1(pc),Lista2
	move.l	d1,Lista1
	move.w	Antal2(pc),d1
	move.w	Antal1(pc),Antal2
	move.w	d1,Antal1
.m5
	tst.w	d2
	beq.s	.m6
	move.l	Lista2(pc),d1			; and once more
	move.l	Lista1(pc),Lista2
	move.l	d1,Lista1
	move.w	Antal2(pc),d1
	move.w	Antal1(pc),Antal2
	move.w	d1,Antal1
.m6
	move.w	#43,d7
.jump
	add.w	d0,(a0)+
	addq.w	#2,a0
	add.w	d2,(a0)+
	dbf	d7,.jump
; the ground gets darker far away: 15 waits in the copperlist
	move.w	KamY(pc),d0
	cmp.w	GammalHojd(pc),d0		; same height as the last frame
	beq.s	MarkKlar
	move.w	d0,GammalHojd
	neg.w	d0
	lea	CopMark(pc),a0
	lea	MarkFade(pc),a1
	move.w	#1500,d2
	move.w	#14,d7
.ground
	move.w	d0,d3
	move.w	d2,d4
	addi.w	#400,d4
	beq.s	.skip
	move.w	d0,d1
	muls.w	#400,d1				; y = height * 400 / z
	divs.w	d4,d1
	addi.w	#171,d1
	move.w	(a1)+,6(a0)			; colour 0 and 1
	move.w	(a1)+,$a(a0)
	cmp.w	#255,d1				; under the screen ?
	blt.s	.ok
	move.w	#0,6(a0)			; then black
	move.w	#0,$a(a0)
	move.w	#255,d1
.ok
	move.b	d1,(a0)
.skip
	subi.w	#100,d2
	lea	$c(a0),a0
	dbf	d7,.ground

MarkKlar:
	rts

	include	"part4/mark.s"

*============================================================================
* All the objects: find those we see, sort them, and draw from behind
*============================================================================
Objekt:
	lea	ObjektTab(pc),a1
	lea	SortTab(pc),a3
	lea	SinTab15(pc),a4
	lea	$b4(a4),a5
	move.w	Blick(pc),d1
	add.w	d1,d1
	move.w	0(a5,d1.w),d5
	move.w	0(a4,d1.w),d6
	movem.w	KamX(pc),a4-a6
	move.w	#-1,a0				; number of objects -1
	move.w	#14,d7				; 15 objects
.find
	move.l	(a1)+,a2
	movem.w	0(a2),d0-d2
	sub.w	a4,d0
	sub.w	a5,d1
	sub.w	a6,d2
	move.w	d6,d3
	move.w	d6,d4
	muls.w	d2,d4
	muls.w	d5,d2
	muls.w	d0,d3
	muls.w	d5,d0
	sub.l	d3,d2
	add.l	d2,d2
	swap	d2
	add.l	d4,d0
	add.l	d0,d0
	swap	d0
	cmp.w	#1500,d2			; too far away ?
	bge.s	.hidden
	cmp.w	#-250,d2			; behind us ?
	ble.s	.hidden
	addi.w	#400,d2
	muls.w	#400,d0
	muls.w	#400,d1
	divs.w	d2,d0
	divs.w	d2,d1
	cmp.w	#$fe56,d0			; to the left ?
	blt.s	.hidden
	cmp.w	#250,d0				; to the right ?
	bgt.s	.hidden
	cmp.w	#-132,d1
	blt.s	.hidden
	cmp.w	#200,d1
	bgt.s	.hidden
	subi.w	#400,d2
	addq.w	#1,a0
	move.l	a2,(a3)+			; address and distance
	move.w	d2,(a3)+
.hidden
	dbf	d7,.find
	move.w	a0,d5
	lea	CUSTOM,a6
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
	move.l	(a1)+,a0
	move.w	(a1)+,Ljus			; distance = how much light
	movem.l	d5/a1,-(sp)
; turn the points and make perspective
	move.l	$18(a0),a1
	lea	Punkter(pc),a2
	lea	PktRot(pc),a3
	move.w	Blick(pc),d1
	lea	SinTab15(pc),a4
	lea	$b4(a4),a5
	add.w	d1,d1
	move.w	0(a5,d1.w),d5
	move.w	0(a4,d1.w),d6
	movem.w	0(a0),a4-a6
	sub.w	KamX(pc),a4
	sub.w	KamY(pc),a5
	sub.w	KamZ(pc),a6
	move.w	$1c(a0),d7
	subq.w	#1,d7
.point
	movem.w	(a1)+,d0-d2
	add.w	a4,d0
	add.w	a5,d1
	add.w	a6,d2
	move.w	d6,d3
	move.w	d6,d4
	muls.w	d2,d4
	muls.w	d5,d2
	muls.w	d0,d3
	muls.w	d5,d0
	sub.l	d3,d2
	add.l	d2,d2
	swap	d2
	add.l	d4,d0
	add.l	d0,d0
	swap	d0
	movem.w	d0-d2,(a3)			; the light needs these
	move.w	d2,4(a2)			; the sorting needs this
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
	addq.w	#8,a3
	dbf	d7,.point
	lea	CUSTOM,a6
	bsr.w	RitaObjekt
	movem.l	(sp)+,d5/a1
	dbf	d5,.object
.skip
	rts

	include	"part4/lists.s"

*----------------------------------------------------------------------------
* Draw one object that turns around itself. (not used here either)
*----------------------------------------------------------------------------
RitaVriden:
	move.l	$18(a0),a1
	lea	Punkter(pc),a2
	movem.w	6(a0),d0-d2
	bsr.w	Vinklar
	movem.w	d0-d2,6(a0)
	movem.w	(a0),d3-d5
	move.w	$1c(a0),d7
	move.l	a0,-(sp)
	bsr.w	RoteraPkt
	move.l	(sp)+,a0
	bsr.w	RitaObjekt
	rts

*============================================================================
* Draw one object.	a0 = the object
*
* First the light. For every surface we see:
*   1. the middle of the surface = average of all points
*   2. the normal = cross product of two edges, made 2000 long
*   3. the direction to the lamp, 2000 long too. The lamp is on my head
*   4. normal * direction = cos of the angle between them -> 15 colours
*   5. and darker far away
* The colour is written directly into the surface, so FyllYta knows nothing about it.
*============================================================================
RitaObjekt:
	move.l	$c(a0),a1
	lea	YtSort(pc),a2
	lea	Punkter(pc),a3
	lea	PktRot(pc),a4
	move.w	#15,d1				; 15 = full light
	move.w	Ljus(pc),d0
	subi.w	#750,d0				; closer than 750 is full light
	ble.s	.full
	ext.l	d0
	divu.w	#50,d0				; one step darker every 50
	sub.w	d0,d1
.full
	move.w	d1,Ljus
	move.w	#0,a6				; number of the surface
	clr.w	Ytor
	cmpi.w	#$7530,(a1)
	beq.w	.linjer
.ytor
	lea	(a1),a5
	move.b	(a5)+,d0
	ext.w	d0
	lsl.w	#3,d0
	move.b	(a5)+,d1
	ext.w	d1
	lsl.w	#3,d1
	move.b	(a5)+,d2
	ext.w	d2
	lsl.w	#3,d2
	btst.b	#0,$f(a1)			; seen from both sides ?
	beq.s	.middle
; which way does it turn ?
	movem.w	0(a3,d1.w),d3-d4
	movem.w	0(a3,d2.w),d5-d6
	sub.w	0(a3,d0.w),d3
	sub.w	2(a3,d0.w),d4
	sub.w	0(a3,d0.w),d5
	sub.w	2(a3,d0.w),d6
	muls.w	d3,d6
	muls.w	d5,d4
	sub.l	d4,d6
	bge.w	.back				; we see the back of it
.middle
	movem.w	0(a4,d0.w),d5-d7
	add.w	0(a4,d1.w),d5
	add.w	2(a4,d1.w),d6
	add.w	4(a4,d1.w),d7
	add.w	0(a4,d2.w),d5
	add.w	2(a4,d2.w),d6
	add.w	4(a4,d2.w),d7
	moveq	#3,d4				; number of points
	move.b	(a5)+,d3			; more than 3 ?
	blt.s	.div
.sum
	addq.w	#1,d4
	ext.w	d3
	lsl.w	#3,d3
	add.w	0(a4,d3.w),d5
	add.w	2(a4,d3.w),d6
	add.w	4(a4,d3.w),d7
	move.b	(a5)+,d3
	bge.s	.sum
.div
	cmp.w	#4,d4
	bne.s	.div2
	asr.w	#2,d5				; 4 points is easy
	asr.w	#2,d6
	asr.w	#2,d7
	bra.s	.normal
.div2
	ext.l	d5
	ext.l	d6
	ext.l	d7
	divs.w	d4,d5
	divs.w	d4,d6
	divs.w	d4,d7
.normal
	movem.w	d5-d7,Mitten
	movem.w	0(a4,d2.w),d5-d7
	movem.w	0(a4,d1.w),d2-d4
	sub.w	0(a4,d0.w),d2
	sub.w	2(a4,d0.w),d3
	sub.w	4(a4,d0.w),d4
	sub.w	0(a4,d0.w),d5
	sub.w	2(a4,d0.w),d6
	sub.w	4(a4,d0.w),d7
	move.w	d3,d0				; cross product
	muls.w	d7,d0
	move.w	d4,d1
	muls.w	d6,d1
	sub.l	d1,d0
	move.w	d4,d1
	muls.w	d5,d1
	muls.w	d2,d7
	sub.l	d7,d1
	muls.w	d6,d2
	muls.w	d5,d3
	sub.l	d3,d2
	bsr.w	Langd				; how long is it ?
	muls.w	#2000,d0			; make it 2000
	divs.w	d5,d0
	muls.w	#2000,d1
	divs.w	d5,d1
	muls.w	#2000,d2
	divs.w	d5,d2
	movem.w	d0-d2,Normal
; from the middle to the lamp
	moveq	#0,d0
	moveq	#-20,d1				; y = -20
	moveq	#-100,d2			; z = -100
	sub.w	Mitten(pc),d0
	sub.w	Mitten+2(pc),d1
	sub.w	Mitten+4(pc),d2
	bsr.w	Langd
	muls.w	#2000,d0
	divs.w	d5,d0
	muls.w	#2000,d1
	divs.w	d5,d1
	muls.w	#2000,d2
	divs.w	d5,d2
; scalar product
	muls.w	Normal(pc),d0
	muls.w	Normal+2(pc),d1
	muls.w	Normal+4(pc),d2
	add.l	d2,d1
	add.l	d1,d0
	divs.w	#2000,d0			; 2000*2000 -> -2000..2000
	muls.w	#7,d0				; -7..7
	divs.w	#2000,d0
	addq.w	#7,d0				; 0..14
	mulu.w	Ljus(pc),d0			; distance
	lsr.w	#4,d0
	neg.w	d0				; colour 2..., negative = end of the points
	subq.w	#2,d0
	tst.b	d0
	ble.s	.neg
	neg.b	d0
.neg
	move.b	d0,-1(a5)			; there !
	addq.w	#1,Ytor
	move.w	Mitten+4(pc),(a2)+		; z for the sorting
	move.w	a6,(a2)+
.back
	addq.w	#1,a6
	lea	$10(a1),a1
	cmpi.w	#$7530,(a1)
	bne.w	.ytor
.linjer
	move.w	Ytor(pc),d4
	move.l	$14(a0),a1
	move.w	#$200,d6
.linje
	cmpi.w	#$7530,(a1)
	beq.s	.bollar
	move.b	(a1)+,d0
	ext.w	d0
	lsl.w	#3,d0
	move.w	4(a3,d0.w),d1
	move.b	(a1)+,d0
	ext.w	d0
	lsl.w	#3,d0
	add.w	4(a3,d0.w),d1
	asr.w	#1,d1
	move.w	d1,(a2)+
	move.w	d6,(a2)+
	addq.b	#1,d6
	addq.w	#1,d4
; oops, a1 it should be !!
	addq.l	#2,a3
	bra.s	.linje

*----------------------------------------------------------------------------
* Hoppsan! a3 is Punkter, the list is in a1. So the colour of the first line is read as one
* more line (number 1, it is a black dot in the corner), and the depth of everything after this is wrong.
* Nobody noticed, because nothing is sorted in objects with lines.
*----------------------------------------------------------------------------
.bollar
	move.l	$10(a0),a1
	move.w	#$100,d6
.boll
	cmpi.w	#$7530,(a1)+
	beq.s	.sort
	move.b	-1(a1),d0
	ext.w	d0
	lsl.w	#3,d0
	move.w	4(a3,d0.w),(a2)+
	move.w	d6,(a2)+
	addq.b	#1,d6
	addq.w	#1,d4
	bra.s	.boll
.sort
	subq.w	#2,d4
	blt.s	.draw				; only one thing
	tst.w	$1e(a0)				; does it need sorting ?
	beq.s	.draw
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
	lea	CUSTOM,a6
	addq.w	#1,d4
	blt.s	.done
	move.w	d4,d7
	move.w	#$8400,DMACON(a6)		; blitter nasty on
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

	include	"part4/ljusvars.s"

*============================================================================
* Fill a surface.	d0 = number	a0 = object	a1 = screen
*
* Look in part 3 for how it works. (That one can do transparent surfaces too)
*============================================================================
FyllYta:
	lea	Punkter(pc),a3
	move.l	$c(a0),a4
	asl.w	#4,d0
	lea	0(a4,d0.w),a4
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
	cmp.w	#16,d5
	blt.w	.outside
	cmp.w	#184,d7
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
	sub.w	d0,d2				; to the right ?
	bpl.s	.right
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
.wait
	btst.b	#6,DMACONR(a6)
	bne.s	.wait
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
	cmp.w	#16,d7
	bge.s	.top
	subi.w	#16,d7
	neg.w	d7
	lsr.w	#6,d1
	sub.w	d7,d1
	lsl.w	#6,d1
	add.w	d2,d1
	mulu.w	#70,d7
	lea	0(a2,d7.w),a2
	move.w	#16,d7
.top
	move.w	d1,d4
	lsr.w	#6,d4
	add.w	d7,d4
	subi.w	#185,d4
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
	bne.s	.blit
	move.b	#48,d3				; D = A and not B
.blit
	move.w	d3,BLTCON0(a6)
	move.l	a3,BLTDPT(a6)
	move.l	a3,BLTAPT(a6)
	move.l	a2,BLTBPT(a6)
	move.w	d1,BLTSIZE(a6)
	lsr.b	#1,d5
	lea	$2c(a3),a3
	bsr.w	WaitBlit
	dbf	d4,.plane
; clear the buffer again
	move.l	#PolyBuf,BLTDPT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	(sp)+,BLTDMOD(a6)
	move.w	(sp)+,BLTSIZE(a6)
.outside
	rts

	include	"part4/fyllvars.s"

*============================================================================
* Draw a line in all planes, darker far away.	d0 = number of the line
*============================================================================
RitaLinje:
	move.l	$14(a0),a2
	lea	Punkter(pc),a3
	ext.w	d0
	lsl.w	#2,d0
	move.b	0(a2,d0.w),d4
	move.b	1(a2,d0.w),d5
	move.b	2(a2,d0.w),d0
	ext.w	d0
	mulu.w	Ljus(pc),d0			; colour * light / 16
	lsr.w	#4,d0
	move.w	d0,LinjeFarg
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
	cmp.w	#184,d1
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
	cmp.w	#184,d3
	blt.s	.draw
	move.w	#184,d4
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
	move.w	#184,d3
.draw
	lea	OctantTab(pc),a4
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
.wait
	btst.b	#6,DMACONR(a6)
	bne.s	.wait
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
	move.w	LinjeFarg(pc),d6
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

	include	"part4/linjevars.s"

*============================================================================
* Draw a ball, 16*16 pixels in 8 sizes.		d0 = number of the ball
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
	lsl.l	#8,d1				; kind of ball * 4096
	lsl.l	#4,d1
	lea	0(a4,d1.w),a4
	move.b	1(a2,d0.w),d3
	ext.w	d3
	lsl.w	#3,d3
	movem.w	0(a3,d3.w),d0-d2
	cmp.w	#8,d1
	ble.w	.outside
	cmp.w	#192,d1
	bgt.s	.outside
	cmp.w	#8,d0
	ble.w	.outside
	cmp.w	#$158,d0
	bgt.s	.outside
	addi.w	#250,d2				; how far away gives the size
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
.wait
	btst.b	#6,DMACONR(a6)
	bne.s	.wait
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

*============================================================================
* Fast square root:	d5 = sqrt(d0*d0 + d1*d1 + d2*d2)
*
* Find the highest bit, half of that number is a good guess. Then two rounds of
* x = (x + n/x) / 2 and nobody can see the difference.
*============================================================================
Langd:
	movem.w	d0-d2,-(sp)
	muls.w	d0,d0
	muls.w	d1,d1
	muls.w	d2,d2
	add.l	d2,d1
	add.l	d1,d0
	move.l	d0,d3
	moveq	#31,d4
.bit
	btst.l	d4,d3
	dbne	d4,.bit
	lsr.w	#1,d4				; 2 ^ (n/2)
	moveq	#0,d5
	bset.l	d4,d5
	divu.w	d5,d3
	add.w	d3,d5
	lsr.w	#1,d5
	move.l	d0,d3				; once more
	divu.w	d5,d3
	add.w	d3,d5
	lsr.w	#1,d5
	movem.w	(sp)+,d0-d2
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
	blt.s	.skip2
	subi.w	#360,d0
.skip2
	tst.w	d1
	bge.s	.skip3
	addi.w	#360,d1
.skip3
	cmp.w	#360,d1
	blt.s	.skip4
	subi.w	#360,d1
.skip4
	tst.w	d2
	bge.s	.skip5
	addi.w	#360,d2
.skip5
	cmp.w	#360,d2
	blt.s	.skip6
	subi.w	#360,d2
.skip6
	rts

*----------------------------------------------------------------------------
* Joystick in port 2.	out: d3 bit 0 = right 1 = left 2 = down 3 = up 4 = fire
*
* Used while I tested the movements. Not called any more.
*----------------------------------------------------------------------------
Joystick:
	clr.w	d3
	move.w	JOY1DAT(a6),d4
	btst.b	#7,CIAAPRA			; fire ?
	bne.s	.skip
	bset.l	#4,d3
.skip
	btst.l	#1,d4
	beq.s	.skip2
	bset.l	#0,d3
.skip2
	btst.l	#9,d4
	beq.s	.skip3
	bset.l	#1,d3
.skip3
	move.w	d4,d5				; up and down are xor of two bits
	lsr.w	#1,d5
	eor.w	d5,d4
	btst.l	#0,d4
	beq.s	.skip4
	bset.l	#2,d3
.skip4
	btst.l	#8,d4
	beq.s	.skip5
	bset.l	#3,d3
.skip5
	rts

*----------------------------------------------------------------------------
* Turn d7 points around the angles d0-d2 and the point d3-d5. Used by RitaVriden = never.
*----------------------------------------------------------------------------
RoteraPkt:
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
	lea	Matris(pc),a3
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
	movem.w	(sp)+,a4-a6
	subq.w	#1,d7
.point
	movem.w	(a1),d0-d2
	sub.w	a4,d0
	sub.w	a5,d1
	sub.w	a6,d2
	muls.w	(a3),d0
	muls.w	2(a3),d1
	muls.w	4(a3),d2
	add.l	d2,d1
	add.l	d1,d0
	add.l	d0,d0
	swap	d0
	movem.w	(a1),d1-d3
	sub.w	a4,d1
	sub.w	a5,d2
	sub.w	a6,d3
	muls.w	6(a3),d1
	muls.w	8(a3),d2
	muls.w	$a(a3),d3
	add.l	d3,d2
	add.l	d2,d1
	add.l	d1,d1
	swap	d1
	movem.w	(a1)+,d2-d4
	sub.w	a4,d2
	sub.w	a5,d3
	sub.w	a6,d4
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
	movem.w	d0-d2,(a2)
	addq.w	#6,a2
	dbf	d7,.point
	lea	CUSTOM,a6
	rts

	include	"part4/matris.s"

*----------------------------------------------------------------------------
* Turn d7 points on the ground around y.	d0 = angle	d1 = height (the same for all)
*----------------------------------------------------------------------------
RoteraMark:
	lea	SinTab15(pc),a3
	lea	$b4(a3),a4
	add.w	d0,d0
	move.w	0(a4,d0.w),d5
	move.w	0(a3,d0.w),d6
	subq.w	#1,d7
.point
	move.w	(a1)+,d0
	addq.w	#2,a1				; y is always d1
	move.w	(a1)+,d2
	move.w	d6,d3
	move.w	d6,d4
	muls.w	d2,d4
	muls.w	d5,d2
	muls.w	d0,d3
	muls.w	d5,d0
	sub.l	d3,d2
	add.l	d2,d2
	swap	d2
	add.l	d4,d0
	add.l	d0,d0
	swap	d0
	movem.w	d0-d2,(a2)
	addq.w	#6,a2
	dbf	d7,.point
	rts

*----------------------------------------------------------------------------
* Fade.	d5 = 0-16	d6 = distance to the next colour	d7 = number of colours
*----------------------------------------------------------------------------
SattFarger:
	movem.l	d0-d7,-(sp)
	subq.w	#1,d7
.colour
	move.w	(a1)+,d0
	moveq	#0,d2
	moveq	#2,d4				; r, g, b
	move.w	#$f00,d3
.rgb
	move.w	d0,d1
	and.w	d3,d1
	mulu.w	d5,d1
	lsr.w	#4,d1
	and.w	d3,d1
	or.w	d1,d2
	lsr.w	#4,d3
	dbf	d4,.rgb
	move.w	d2,2(a2)
	lea	0(a2,d6.w),a2
	dbf	d7,.colour
	movem.l	(sp)+,d0-d7
	rts

*----------------------------------------------------------------------------
* Swap the two screens and wait for the vbl. The first 16 lines are not shown.
*----------------------------------------------------------------------------
BytSkarm:
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmp.l	#$13600,d0
	bne.s	BytSkarm
	move.l	Ritas(pc),d0
	move.l	Visas(pc),Ritas
	move.l	d0,Visas
	addi.l	#$b00,d0
	lea	CopPlanes(pc),a0
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addi.l	#44,d0
	swap	d0
	move.w	d0,$a(a0)
	swap	d0
	move.w	d0,$e(a0)
	addi.l	#44,d0
	swap	d0
	move.w	d0,$12(a0)
	swap	d0
	move.w	d0,$16(a0)
	addi.l	#44,d0
	swap	d0
	move.w	d0,$1a(a0)
	swap	d0
	move.w	d0,$1e(a0)
	move.l	Ritas(pc),a0
	add.w	#$b00,a0			; and clear the other one, 16 lines down
	bsr.w	WaitBlit
	move.l	a0,BLTDPT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#0,BLTDMOD(a6)
	move.w	#$a816,BLTSIZE(a6)		; 672 lines x 22 words
	rts

WaitBlit:
	btst.b	#6,DMACONR(a6)
	bne.s	WaitBlit
	rts

	include	"part4/vars.s"

	include	"part4/objects.s"

	include	"part4/sintab.s"

	include	"part4/copper.s"

	include	"part4/multab.s"
BollBild:					; 8 sizes, 4 planes interleaved
	incbin	"gfx/part4_balls_256x16x4.raw"	; 2048 bytes
BollMask:
	incbin	"gfx/part4_ballmask_256x16x4.raw"	; 2048 bytes

	include	"part4/buffers.s"
