*----------------------------------------------------------------------------
* Part7.s - Ollesboll
* Part 7: OLLESBOLL. 42 surfaces, 4 bitplanes.
*
* How to do this without drawing every surface:
*
* All surfaces are parts of one big area, so one single fill is enough for the
* whole ball. A fill changes the plane at every line it meets. So a line between
* two surfaces is only needed in the planes where the colours of them are different !
*
*   1. every line has a colour word, and it is 0 from the start
*   2. for each surface we see: eor its colour to the colour word of all its lines
*   3. draw each line one time, in the planes with a 1 in the colour word
*   4. fill all 4 planes with one blit
*
* 100 lines and one fill for 42 polygons. No sorting, a ball never hides itself.
*----------------------------------------------------------------------------

	include	"hardware.i"

	org	$35500


Start:
	lea	CUSTOM,a6
	move.l	#$ffffffff,BLTAFWM(a6)
	bsr.w	BytSkarm
; 2 screens with 4 planes
	lea	Screen1,a0
	move.l	#$5000,d7
.clear
	clr.l	(a0)+
	subq.l	#1,d7
	bgt.s	.clear
	move.l	#Copper,COP1LC(a6)
; Make the multiplication table: 256*256 bytes, every byte is a*b/128 for a and
; b from -128 to 127. With coordinate*256 in a register and the other factor as
; displacement, one "move.b d8(a3,d0.w),d1" is a multiplication. 14 cycles !
	lea	MulTab(pc),a1
	moveq	#-127,d0
	move.w	#255,d7				; a = -128
.loop
	moveq	#-127,d1
.mula
	move.w	#255,d6
.loop2
	move.b	d0,d2
.mulb
	ext.w	d2
	muls.w	d1,d2
	lsr.w	#7,d2
	move.b	d2,(a1)+
	addq.w	#1,d1
	dbf	d6,.loop2
	addq.w	#1,d0
	dbf	d7,.loop
	bsr.w	Init
; fade in the floor
	moveq	#0,d5
	move.w	#15,d7
.in
	movem.w	d5/d7,-(sp)
	lea	Colours(pc),a1
	lea	CopGolv(pc),a2
	move.w	#8,d6
	move.w	#7,d7
	bsr.w	Fade
	movem.w	(sp)+,d5/d7
	addq.w	#1,d5
	bsr.w	WaitVBL
	dbf	d7,.in
	bsr.w	Kor
; and out
	moveq	#15,d5
	move.w	#15,d7
.out
	movem.w	d5/d7,-(sp)
	lea	Colours(pc),a1
	lea	CopGolv(pc),a2
	move.w	#8,d6
	move.w	#7,d7
	bsr.w	Fade
	movem.w	(sp)+,d5/d7
	subq.w	#1,d5
	bsr.w	WaitVBL
	dbf	d7,.out
	rts

	include	"part7/colours.s"

*============================================================================
* Make the ball: points, lines and surfaces.
*============================================================================
Init:
; (what is this ? The points are not made yet, so we multiply zeros here)
	lea	Klot(pc),a0
	move.w	#149,d7
.mul0
	move.w	(a0),d0
	lsl.w	#8,d0
	move.w	d0,(a0)+
	dbf	d7,.mul0
; line * 160
	lea	YTab(pc),a0
	move.w	#0,d0
	move.w	#255,d7
.ytab
	move.w	d0,d1
	muls.w	#160,d1
	move.l	d1,(a0)+
	addq.w	#1,d0
	dbf	d7,.ytab
; 5 rings with 10 points on each
	lea	Klot(pc),a0
	lea	SinTab15(pc),a1
	lea	$b4(a1),a2
	move.w	#108,d0				; the first ring, 108 degrees
	move.w	#4,d7
.ring
	move.w	d0,d1
	add.w	d1,d1
	move.w	0(a1,d1.w),d2
	muls.w	#64,d2				; radius 64
	add.l	d2,d2
	swap	d2
	move.w	0(a2,d1.w),d1
	muls.w	#64,d1
	add.l	d1,d1
	swap	d1
	neg.w	d1
	move.w	#18,d3
	move.w	#9,d6				; 10 points
.point
	move.w	d3,d4
	add.w	d4,d4
	move.w	0(a2,d4.w),d5
	muls.w	d1,d5
	add.l	d5,d5
	swap	d5
	move.w	d2,(a0)+
	move.w	d5,(a0)+
	move.w	0(a1,d4.w),d5
	muls.w	d1,d5
	add.l	d5,d5
	swap	d5
	move.w	d5,(a0)+
	addi.w	#36,d3				; 36 degrees to the next one
	dbf	d6,.point
	addi.w	#36,d0				; and to the next ring
	dbf	d7,.ring
; lines around. from*8, to*8, colour
	lea	Linjer(pc),a0
	moveq	#0,d0
	move.w	#4,d7
.varv
	move.w	d0,d5
	move.w	#9,d6
.varv2
	lsl.w	#3,d0
	move.w	d0,(a0)+
	lsr.w	#3,d0
	addq.w	#1,d0
	lsl.w	#3,d0
	move.w	d0,(a0)+
	lsr.w	#3,d0
	clr.w	(a0)+
	dbf	d6,.varv2
	lsl.w	#3,d5				; the last one goes back to the first
	move.w	d5,-4(a0)
	dbf	d7,.varv
; lines from pole to pole. (the last one of these goes from ring 4 to 5... and that one does not
; exist, so make it end in the first)
	moveq	#0,d0
	move.w	#9,d7
.langs
	move.w	d0,d5
	move.w	d0,d1
	move.w	#4,d6
.langs2
	lsl.w	#3,d1
	move.w	d1,(a0)+
	lsr.w	#3,d1
	addi.w	#10,d1
	lsl.w	#3,d1
	move.w	d1,(a0)+
	lsr.w	#3,d1
	clr.w	(a0)+
	dbf	d6,.langs2
	lsl.w	#3,d5
	move.w	d5,-4(a0)
	addq.w	#1,d0
	dbf	d7,.langs
; the two big surfaces at the poles, 10 lines on each
	lea	Ytor(pc),a0
	moveq	#0,d0
	move.w	#40,d1
	move.w	#9,d7
.poler
	move.w	d0,d2
	move.w	d1,d3
	mulu.w	#6,d2
	mulu.w	#6,d3
	move.w	d2,(a0)
	move.w	d3,$16(a0)
	addq.w	#2,a0
	addq.w	#1,d0
	addq.w	#1,d1
	dbf	d7,.poler
	move.w	#-2,(a0)
	move.w	#-2,$16(a0)
	lea	$18(a0),a0
; and 4 rings with 10 surfaces, 4 lines on each. We only know the points of the
; corners, so search for the lines
	moveq	#0,d0
	moveq	#10,d1
	move.w	#3,d7
.ytor
	move.w	d0,a2
	move.w	d1,a3
	move.w	#9,d6
.yta
	move.w	d0,d2
	move.w	d1,d3
	bsr.w	SokLinje			; 1. from point to point on this ring
	move.w	d4,(a0)+
	move.w	d1,d2				; 2. between the rings
	move.w	d1,d3
	addq.w	#1,d3
	bsr.w	SokLinje
	move.w	d4,(a0)+
	bge.s	.y1
	move.w	a3,d3				; not found: the last on the ring
	bsr.w	SokLinje
	move.w	d4,-2(a0)
.y1
	move.w	d0,d2				; 3. the ring below
	move.w	d1,d3
	addq.w	#1,d2
	addq.w	#1,d3
	move.w	d7,-(sp)
	neg.w	d7
	addq.w	#3,d7
	mulu.w	#10,d7
	addi.w	#10,d7
	cmp.w	d7,d2
	blt.s	.y2
	move.w	a2,d2
	move.w	a3,d3
.y2
	move.w	(sp)+,d7
	bsr.w	SokLinje
	move.w	d4,(a0)+
	bge.s	.y3
	move.w	a2,d2
	move.w	a3,d3
	bsr.w	SokLinje
	move.w	d4,-2(a0)
.y3
	move.w	d0,d2				; 4. this one
	move.w	d0,d3
	addq.w	#1,d3
	bsr.w	SokLinje
	move.w	d4,(a0)+
	bge.s	.y4
	move.w	a2,d3
	bsr.w	SokLinje
	move.w	d4,-2(a0)
.y4
	move.w	#-2,(a0)+
	addq.w	#1,d0
	addq.w	#1,d1
	dbf	d6,.yta
	dbf	d7,.ytor
; coordinate * 256
	lea	Klot(pc),a0
	move.w	#149,d7
.mul
	move.w	(a0),d0
	lsl.w	#8,d0
	move.w	d0,(a0)+
	dbf	d7,.mul
	rts

*----------------------------------------------------------------------------
* Find the line between point d2 and d3. d4 = number*6, or -2 if there is no such line
*----------------------------------------------------------------------------
SokLinje:
	movem.w	d6-d7,-(sp)
	lsl.w	#3,d2
	lsl.w	#3,d3
	lea	Linjer(pc),a1
	moveq	#-1,d4
.next
	addq.w	#1,d4
	cmp.w	#100,d4
	bge.s	.slut
	movem.w	(a1),d6-d7
	addq.w	#6,a1
	cmp.w	d2,d6
	bne.s	.tvart
	cmp.w	d3,d7
	beq.s	.found
.tvart
	exg	d6,d7				; try the other way around
	cmp.w	d2,d6
	bne.s	.next
	cmp.w	d3,d7
	bne.s	.next
.found
	mulu.w	#6,d4
	lsr.w	#3,d2
	lsr.w	#3,d3
	movem.w	(sp)+,d6-d7
	rts
.slut
	lsr.w	#3,d2
	lsr.w	#3,d3
	movem.w	(sp)+,d6-d7
	moveq	#-2,d4
	rts

*============================================================================
* One frame for every round. Tid counts down from 500.
*============================================================================
Kor:
; clear the last ball here, backwards. (Hm, RensaAdr is 0 the first two times. Then
; we clear from address 0 and down, that is the end of the chipmem ! Lucky)
	move.l	RensaAdr(pc),a0
	move.l	RensaAdr2(pc),RensaAdr
	bsr.w	WaitBlit
	move.l	a0,BLTDPT(a6)
	move.l	#$1000002,BLTCON0(a6)		; clear, descending
	move.w	#$14,BLTDMOD(a6)
	move.w	#$820a,BLTSIZE(a6)		; 130 lines * 4 planes, 10 words
; the first 16 frames: fade in
	cmpi.w	#$1e4,Tid
	ble.s	.noin
	lea	KlotCols(pc),a1
	lea	CopCols(pc),a2
	move.w	FadeLage(pc),d5
	moveq	#4,d6
	move.w	#16,d7
	bsr.w	Fade
	addq.w	#1,FadeLage
.noin
; the last 16: fade out
	cmpi.w	#16,Tid
	bge.s	.noout
	lea	KlotCols(pc),a1
	lea	CopCols(pc),a2
	move.w	FadeLage(pc),d5
	moveq	#4,d6
	move.w	#16,d7
	bsr.w	Fade
	subq.w	#1,FadeLage
.noout
; bounce
	move.w	StudsVinkel(pc),d0
	add.w	StudsSteg(pc),d0
	move.w	d0,StudsVinkel
	bge.s	.up
	move.w	StudsSteg(pc),d1
	neg.w	d1
	move.w	d1,StudsSteg
.up
	cmp.w	#180,d0
	blt.s	.ok
	move.w	StudsSteg(pc),d1
	neg.w	d1
	move.w	d1,StudsSteg
.ok
	addi.w	#180,d0
	add.w	d0,d0
	lea	SinTab15(pc),a0
	move.w	0(a0,d0.w),d0
	muls.w	#80,d0
	add.l	d0,d0
	swap	d0
	addi.w	#180,d0				; the floor
	move.w	d0,YPos
; turn
	movem.w	Vinklar(pc),d0-d2
	addq.w	#2,d0
	addq.w	#1,d1
	addq.w	#2,d2
	cmp.w	#360,d0
	blt.s	.x
	subi.w	#360,d0
.x
	cmp.w	#360,d1
	blt.s	.y
	subi.w	#360,d1
.y
	cmp.w	#360,d2
	blt.s	.z
	subi.w	#360,d2
.z
	movem.w	d0-d2,Vinklar
	lea	Klot(pc),a1
	lea	KlotRot(pc),a2
	movem.w	Vinklar(pc),d0-d2
	movem.w	XPos(pc),d3-d4
	move.w	#50,d7				; 50 points
	bsr.w	RoteraPkt
; which surfaces do we see ? It is a ball with the middle in 0,0,0, so everything
; with z < 0 is on our side. And the same z is the light
	lea	Linjer(pc),a0
	lea	KlotRot(pc),a1
	lea	Ytor(pc),a2
	move.l	Ritas(pc),a3
	move.w	#41,d7				; 42 surfaces
.yta
	lea	(a2),a5
	move.w	(a2)+,d0
	move.w	0(a0,d0.w),d0
	move.w	4(a1,d0.w),d6
	move.w	(a2)+,d0
.sum
	move.w	0(a0,d0.w),d0
	add.w	4(a1,d0.w),d6
	move.w	(a2)+,d0
	bge.s	.sum
	tst.w	8(a5)				; 4 lines or 10 ?
	blt.s	.fyra
	ext.l	d6
	divs.w	#10,d6
	bge.s	.nasta
	bra.s	.syns
.fyra
	asr.w	#2,d6
	cmp.w	#-10,d6				; a little bit more than 0, or we see the edges
	bge.s	.nasta
.syns
	neg.w	d6
	lsr.w	#2,d6				; colour = z / 4 + 1
	addq.w	#1,d6
	cmp.w	#16,d6
	blt.s	.farg
	moveq	#15,d6
.farg
	move.w	(a5)+,d0
	blt.s	.nasta
.eor
	eor.w	d6,4(a0,d0.w)
	move.w	(a5)+,d0
	bge.s	.eor
.nasta
	dbf	d7,.yta
; draw the lines, only in the planes where something changes
	move.w	#$8400,DMACON(a6)		; blitter nasty on
	bsr.w	WaitBlit
	move.w	#$a0,BLTCMOD(a6)
	move.w	#$a0,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	lea	Ytor+442(pc),a0
	lea	YTab(pc),a2
.linje
	addq.w	#6,a0
	tst.w	(a0)
	beq.s	.linje				; no planes at all
	blt.w	.fyll				; end of the list
	movem.w	-4(a0),d1-d2
	move.w	(a0),d6
	clr.w	(a0)				; clear it for the next frame
	movem.w	0(a1,d1.w),d0-d1
	movem.w	0(a1,d2.w),d2-d3
	cmp.w	d1,d3
	beq.s	.linje				; horizontal lines are not needed for the fill
	bhi.s	.ner
	exg	d0,d2
	exg	d1,d3
.ner
	subq.w	#1,d3				; the last pixel is not drawn
	sub.w	d1,d3
	sub.w	d0,d2
	bpl.s	.hoger
	neg.w	d2
	move.w	#11,a4
	cmp.w	d3,d2
	bcs.s	.oct
	move.w	#23,a4
	exg	d2,d3
	bra.s	.oct
.hoger
	move.w	#3,a4
	cmp.w	d3,d2
	bcs.s	.oct
	move.w	#19,a4
	exg	d2,d3
.oct
	add.w	d2,d2
	move.w	d2,d5
	sub.w	d3,d5
	cmp.w	d2,d3
	bcs.s	.sign
	add.w	#64,a4
.sign
	lsl.w	#2,d1
	move.l	0(a2,d1.w),d1
	lea	0(a3,d1.l),a5
	move.w	d0,d1
	lsr.w	#4,d1
	add.w	d1,d1
	lea	0(a5,d1.w),a5
	andi.w	#$f,d0
	ror.w	#4,d0
	ori.w	#$b5a,d0
	move.w	d5,d4
	sub.w	d3,d4
	addq.w	#1,d3
	lsl.w	#6,d3
	addq.w	#2,d3
.wait1
	btst.b	#6,DMACONR(a6)
	bne.s	.wait1
	move.w	d4,BLTAMOD(a6)
	move.w	d2,BLTBMOD(a6)
	move.w	a4,BLTCON1(a6)
	btst.l	#0,d6
	beq.s	.plan2
	move.l	a5,BLTCPT(a6)
	move.l	a5,BLTDPT(a6)
	move.w	d5,BLTAPTL(a6)
	move.w	d0,BLTCON0(a6)
	move.w	d3,BLTSIZE(a6)
.plan2
	lea	$28(a5),a5
	btst.l	#1,d6
	beq.s	.plan3
.wait2
	btst.b	#6,DMACONR(a6)
	bne.s	.wait2
	move.l	a5,BLTCPT(a6)
	move.l	a5,BLTDPT(a6)
	move.w	d5,BLTAPTL(a6)
	move.w	d0,BLTCON0(a6)
	move.w	d3,BLTSIZE(a6)
.plan3
	lea	$28(a5),a5
	btst.l	#2,d6
	beq.s	.plan4
.wait3
	btst.b	#6,DMACONR(a6)
	bne.s	.wait3
	move.l	a5,BLTCPT(a6)
	move.l	a5,BLTDPT(a6)
	move.w	d5,BLTAPTL(a6)
	move.w	d0,BLTCON0(a6)
	move.w	d3,BLTSIZE(a6)
.plan4
	lea	$28(a5),a5
	btst.l	#3,d6
	beq.w	.linje
.wait4
	btst.b	#6,DMACONR(a6)
	bne.s	.wait4
	move.l	a5,BLTCPT(a6)
	move.l	a5,BLTDPT(a6)
	move.w	d5,BLTAPTL(a6)
	move.w	d0,BLTCON0(a6)
	move.w	d3,BLTSIZE(a6)
	bra.w	.linje
.fyll
; one fill for everything
	movem.w	XPos(pc),d0-d1
	addi.w	#64,d0				; down to the right
	addi.w	#64,d1
	mulu.w	#160,d1
	lsr.w	#4,d0
	add.w	d0,d0
	addi.w	#120,d0				; last plane
	ext.l	d0
	add.l	d0,d1
	move.l	Ritas(pc),a0
	lea	0(a0,d1.l),a0
	move.l	a0,RensaAdr2			; clear this one the next time
	bsr.w	WaitBlit
	move.l	a0,BLTAPT(a6)
	move.l	a0,BLTDPT(a6)
	move.l	#$9f00012,BLTCON0(a6)		; A->D, exclusive fill, backwards
	move.w	#$16,BLTAMOD(a6)
	move.w	#$16,BLTDMOD(a6)
	move.w	#$8400,DMACON(a6)		; enable BLITHOG
	move.w	#$8009,BLTSIZE(a6)		; 128 lines * 4 planes, 9 words
	bsr.w	WaitBlit
	move.w	#$400,DMACON(a6)		; disable BLITHOG
	bsr.w	BytSkarm
	subq.w	#1,Tid
	bge.w	Kor
	rts

	include	"part7/tables.s"

*============================================================================
* Turn d7 points.	a1 = from	a2 = to		d0-d2 = angles	d3,d4 = middle
*============================================================================
RoteraPkt:
	movem.w	d3-d4,-(sp)
	lea	MulTab+32639,a3
	lea	SinTab7(pc),a4
	lea	$b4(a4),a5
	add.w	d0,d0
	add.w	d1,d1
	add.w	d2,d2
; make the 3*3 matrix, first x and y
	lea	SinCos(pc),a0			; cos and sin of the angles
	move.w	0(a5,d0.w),(a0)			; cos x
	move.w	0(a4,d0.w),2(a0)		; sin x
	move.w	0(a5,d1.w),4(a0)		; cos y
	move.w	0(a4,d1.w),6(a0)		; sin y
	move.w	0(a5,d2.w),8(a0)		; cos z
	move.w	0(a4,d2.w),$a(a0)		; sin z
	lea	Matris(pc),a5
	move.w	2(a0),$e(a5)
	neg.w	2(a0)
	move.w	4(a0),(a5)
	clr.w	2(a5)
	move.w	(a0),8(a5)
	move.w	6(a0),d0
	move.w	2(a0),d1
	lsl.w	#8,d1				; *256
	add.w	d0,d1
	move.b	0(a3,d1.w),d0			; multiply with the table
	ext.w	d0
	move.w	d0,6(a5)
	move.w	6(a0),d0
	move.w	(a0),d1
	lsl.w	#8,d1
	add.w	d0,d1
	move.b	0(a3,d1.w),d0
	ext.w	d0
	move.w	d0,$c(a5)
	move.w	6(a0),d0
	neg.w	d0
	move.w	d0,4(a5)
	move.w	4(a0),d0
	move.w	2(a0),d1
	lsl.w	#8,d1
	add.w	d0,d1
	move.b	0(a3,d1.w),d0
	ext.w	d0
	move.w	d0,$a(a5)
	move.w	4(a0),d0
	move.w	(a0),d1
	lsl.w	#8,d1
	add.w	d0,d1
	move.b	0(a3,d1.w),d0
	ext.w	d0
	move.w	d0,$10(a5)
; now turn it around z too
	move.w	8(a0),d0
	lsl.w	#8,d0
	add.w	4(a0),d0
	move.b	0(a3,d0.w),d0
	ext.w	d0
	move.w	d0,(a5)
	move.w	$a(a0),d0
	muls.w	4(a0),d0
	neg.w	d0
	lsr.l	#7,d0
	move.w	d0,2(a5)
	move.w	8(a0),d0
	lsl.w	#8,d0
	add.w	6(a5),d0
	move.b	0(a3,d0.w),d0
	ext.w	d0
	move.w	$a(a0),d1
	lsl.w	#8,d1
	add.w	(a0),d1
	move.b	0(a3,d1.w),d1
	ext.w	d1
	add.w	d1,d0
	move.w	8(a0),d2
	lsl.w	#8,d2
	add.w	(a0),d2
	move.b	0(a3,d2.w),d2
	ext.w	d2
	move.w	$a(a0),d3
	lsl.w	#8,d3
	add.w	6(a5),d3
	move.b	0(a3,d3.w),d3
	ext.w	d3
	sub.w	d3,d2
	move.w	d0,6(a5)
	move.w	d2,8(a5)
	move.w	8(a0),d0
	lsl.w	#8,d0
	add.w	$c(a5),d0
	move.b	0(a3,d0.w),d0
	ext.w	d0
	move.w	$a(a0),d1
	lsl.w	#8,d1
	add.w	$e(a5),d1
	move.b	0(a3,d1.w),d1
	ext.w	d1
	add.w	d1,d0
	move.w	8(a0),d2
	lsl.w	#8,d2
	add.w	$e(a5),d2
	move.b	0(a3,d2.w),d2
	ext.w	d2
	move.w	$a(a0),d3
	lsl.w	#8,d3
	add.w	$c(a5),d3
	move.b	0(a3,d3.w),d3
	ext.w	d3
	sub.w	d3,d2
	move.w	d0,$c(a5)
	move.w	d2,$e(a5)
; write the matrix into the code of the rotation !
; write it into the code
	move.b	1(a5),PXX
	move.b	3(a5),PYX
	move.b	5(a5),PZX
	move.b	7(a5),PXY
	move.b	9(a5),PYY
	move.b	$b(a5),PZY
	move.b	$d(a5),PXZ
	move.b	$f(a5),PYZ
	move.b	$11(a5),PZZ
	movem.w	(sp)+,d6/a4
	subq.w	#1,d7
.point
	movem.w	(a1)+,d0-d2
PXX	equ	*+3				; matrix
	move.b	0(a3,d0.w),d3
PYX	equ	*+3				; matrix
	add.b	0(a3,d1.w),d3
PZX	equ	*+3				; matrix
	add.b	0(a3,d2.w),d3
	ext.w	d3
PXY	equ	*+3				; matrix
	move.b	0(a3,d0.w),d4
PYY	equ	*+3				; matrix
	add.b	0(a3,d1.w),d4
PZY	equ	*+3				; matrix
	add.b	0(a3,d2.w),d4
	ext.w	d4
PXZ	equ	*+3				; matrix
	move.b	0(a3,d0.w),d5
PYZ	equ	*+3				; matrix
	add.b	0(a3,d1.w),d5
PZZ	equ	*+3				; matrix
	add.b	0(a3,d2.w),d5
	ext.w	d5
	add.w	d6,d3				; to the middle
	add.w	a4,d4
	movem.w	d3-d5,(a2)
	addq.w	#8,a2
	dbf	d7,.point
	rts

	include	"part7/matris.s"

BytSkarm:
	bsr.w	WaitVBL
	move.l	Ritas(pc),d0
	move.l	Visas(pc),Ritas
	move.l	d0,Visas
	lea	CopPlanes(pc),a0
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addi.l	#40,d0				; the planes are 40 bytes from each other
	swap	d0
	move.w	d0,$a(a0)
	swap	d0
	move.w	d0,$e(a0)
	addi.l	#40,d0
	swap	d0
	move.w	d0,$12(a0)
	swap	d0
	move.w	d0,$16(a0)
	addi.l	#40,d0
	swap	d0
	move.w	d0,$1a(a0)
	swap	d0
	move.w	d0,$1e(a0)
	rts

*----------------------------------------------------------------------------
* Fade colours: every nibble * d5 / 16
*
* a1 = colours   a2 = copperlist (COLORxx,value)
* d5 = light 0-16   d6 = bytes to the next colour   d7 = number of colours
*----------------------------------------------------------------------------
Fade:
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

WaitVBL:
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmp.l	#$13600,d0
	bne.s	WaitVBL
.past
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmp.l	#$13600,d0
	beq.s	.past
	rts

WaitBlit:
	btst.b	#6,DMACONR(a6)
	bne.s	WaitBlit
	rts

	include	"part7/vars.s"

	include	"part7/sintab.s"

	include	"part7/copper.s"

	include	"part7/buffers.s"
