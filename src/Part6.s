*----------------------------------------------------------------------------
* Part6.s - sphere of lines
* Part 6: the same sphere, but now with lines. 98 points and 182 lines.
*
* 2 bitplanes: the lines on the front go to plane 1 and the ones on the back to plane 2, so we
* get a dark back side for free.
*----------------------------------------------------------------------------

	include	"hardware.i"

	org	$35500


Start:
	lea	CUSTOM,a6
	move.l	#$ffffffff,BLTAFWM(a6)
	bsr.w	BytSkarm
; 3 screens with 2 planes
	lea	Screen1,a0
	move.l	#$3c00,d7
.clear
	clr.l	(a0)+
	subq.l	#1,d7
	bgt.s	.clear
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
	move.l	#Copper,COP1LC(a6)
	bsr.w	Init
; fade in the floor
	moveq	#1,d5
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
	moveq	#16,d5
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

	include	"part6/colours.s"

*----------------------------------------------------------------------------
* Make the points, the list of lines and the table of the lines on the screen.
*----------------------------------------------------------------------------
Init:
	lea	Klot(pc),a0
	lea	SinTab15(pc),a1
	lea	$b4(a1),a2
	move.w	#105,d0				; the first ring, 105 degrees
	move.w	#6,d7				; 7 rings
.ring
	move.w	d0,d1
	add.w	d1,d1
	move.w	0(a1,d1.w),d2
	muls.w	#80,d2				; radius 80
	add.l	d2,d2
	swap	d2
	move.w	0(a2,d1.w),d1
	muls.w	#80,d1
	add.l	d1,d1
	swap	d1
	neg.w	d1
	move.w	#12,d3
	move.w	#13,d6				; 14 points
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
	addi.w	#26,d3				; 26 degrees. (14*26 = 364, nobody will see that)
	dbf	d6,.point
	addi.w	#25,d0				; 25 degrees to the next ring
	dbf	d7,.ring
; coordinate * 256
	lea	Klot(pc),a0
	move.w	#$125,d7
.mul
	move.w	(a0),d0
	lsl.w	#8,d0
	move.w	d0,(a0)+
	dbf	d7,.mul
; the lines around: from every point to the next one. All numbers are * 8, the size of
; a turned point
	lea	Linjer(pc),a0
	moveq	#0,d0
	move.w	#6,d7
.varv
	move.w	d0,d5
	move.w	#13,d6
.varv2
	lsl.w	#3,d0
	move.w	d0,(a0)+
	lsr.w	#3,d0
	addq.w	#1,d0
	move.w	d0,d1
	move.w	d5,d4				; last one ?
	addi.w	#14,d4
	cmp.w	d4,d1
	blt.s	.ok
	move.w	d5,d1				; then to the first
.ok
	lsl.w	#3,d1
	move.w	d1,(a0)+
	dbf	d6,.varv2
	dbf	d7,.varv
; and the lines from ring to ring
	moveq	#0,d0
	move.w	#13,d7
.langs
	move.w	d0,d1
	move.w	#5,d6
.langs2
	lsl.w	#3,d1
	move.w	d1,(a0)+
	lsr.w	#3,d1
	addi.w	#14,d1
	lsl.w	#3,d1
	move.w	d1,(a0)+
	lsr.w	#3,d1
	dbf	d6,.langs2
	addq.w	#1,d0
	dbf	d7,.langs
; line * 80
	lea	YTab(pc),a0
	moveq	#0,d0
	move.w	#255,d7
.ytab
	move.w	d0,d1
	mulu.w	#80,d1
	move.w	d1,(a0)+
	addq.w	#1,d0
	dbf	d7,.ytab
	rts

*============================================================================
* One frame for every round. Tid counts down from 500.
*============================================================================
Kor:
; clear only a box around the sphere. Triple buffer: what we clear now was drawn
; some frames ago, so the positions must stand in a queue
	movem.w	XPos(pc),d0-d1
	subi.w	#80,d0				; up to the left
	subi.w	#82,d1
	mulu.w	#80,d1				; 2 planes * 40
	lsr.w	#4,d0
	add.w	d0,d0
	add.w	d0,d1
	move.w	Box2(pc),Box1
	move.w	Box3(pc),Box2
	move.w	d1,Box3
	move.l	Rensas(pc),a0
	move.w	Box2(pc),d1
	lea	-2(a0,d1.w),a0
	bsr.w	WaitBlit
	move.l	a0,BLTDPT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#$10,BLTDMOD(a6)
	move.w	#$520c,BLTSIZE(a6)		; 164 lines * 2 planes, 12 words
; the first 16 frames: fade in
	cmpi.w	#$1e4,Tid
	ble.s	.noin				; <= 484 ?
	lea	KlotCols(pc),a1
	lea	CopCols(pc),a2
	move.w	FadeLage(pc),d5
	moveq	#4,d6
	move.w	#4,d7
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
	move.w	#4,d7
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
	muls.w	#85,d0
	add.l	d0,d0
	swap	d0
	addi.w	#170,d0				; the floor
	move.w	d0,YPos
; turn the points
	lea	Klot(pc),a1
	lea	KlotRot(pc),a2
	movem.w	Vinklar(pc),d0-d2
	subq.w	#1,d0
	bge.s	.x
	addi.w	#360,d0
.x
	subq.w	#2,d1
	bge.s	.y
	addi.w	#360,d1
.y
	subq.w	#2,d2
	bge.s	.z
	addi.w	#360,d2
.z
	movem.w	d0-d2,Vinklar
	movem.w	XPos(pc),d3-d4
	move.w	#98,d7				; 98 points
	bsr.w	RoteraPkt
; draw the lines
	bsr.w	WaitBlit
	move.w	#$50,BLTCMOD(a6)
	move.w	#$50,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	lea	Linjer(pc),a0
	lea	KlotRot(pc),a1
	move.l	Ritas(pc),a2
	lea	YTab(pc),a3
	lea	Octant(pc),a5
	move.w	#$bfa,d5			; or, without fill
	move.w	#181,d7				; 182 lines
.linje
	movem.w	(a0)+,d3-d4
	movem.w	0(a1,d3.w),d0-d1
	movem.w	0(a1,d4.w),d2-d3
	lea	(a2),a4
	tst.w	4(a1,d4.w)			; z < 0 ?
	bge.s	.front
	lea	$28(a2),a4			; then the other plane
.front
	moveq	#0,d4
	sub.w	d1,d3
	bge.s	.l1
	neg.w	d3
.l1
	roxl.b	#1,d4
	sub.w	d0,d2
	bge.s	.l2
	neg.w	d2
.l2
	roxl.b	#1,d4
	move.w	d3,d6
	sub.w	d2,d6
	bge.s	.l3
	exg	d2,d3
.l3
	roxl.b	#1,d4
	move.b	0(a5,d4.w),d4
	add.w	d2,d2
	add.w	d1,d1
	move.w	0(a3,d1.w),d1
	move.w	d0,d6
	lsr.w	#3,d6
	add.w	d1,d6
	add.w	d6,a4
	andi.w	#$f,d0
	ror.w	#4,d0
	or.w	d5,d0
.wait
	btst.b	#6,DMACONR(a6)
	bne.s	.wait
	move.w	d2,BLTBMOD(a6)
	sub.w	d3,d2
	bge.s	.l4
	ori.b	#$40,d4
.l4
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
	dbf	d7,.linje
	bsr.w	WaitBlit
	move.w	#$400,DMACON(a6)		; disable BLITHOG
	bsr.w	BytSkarm
	subq.w	#1,Tid
	bge.w	Kor
; finished: clear the shown screen too. (the next part starts at once)
	bsr.w	WaitBlit
	move.l	Visas(pc),BLTDPT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#0,BLTDMOD(a6)
	move.w	#$8014,BLTSIZE(a6)		; 512 lines x 20 words
	rts

	include	"part6/vars1.s"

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
	movem.w	(sp)+,a4-a5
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
	add.w	a4,d3				; to the middle
	add.w	a5,d4
	movem.w	d3-d5,(a2)
	addq.w	#8,a2
	dbf	d7,.point
	rts

	include	"part6/matris.s"

*----------------------------------------------------------------------------
* Not used, Kor does it better.
*----------------------------------------------------------------------------
RensaSkarm:
	move.l	Rensas(pc),a0
	bsr.w	WaitBlit
	move.l	a0,BLTDPT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#0,BLTDMOD(a6)
	move.w	#$8014,BLTSIZE(a6)		; everything
	rts

BytSkarm:
	bsr.w	WaitVBL
	move.l	Ritas(pc),d0
	move.l	Rensas(pc),Ritas
	move.l	Visas(pc),Rensas
	move.l	d0,Visas
	lea	CopPlanes(pc),a0
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addi.l	#40,d0				; second plane, 40 bytes later
	swap	d0
	move.w	d0,$a(a0)
	swap	d0
	move.w	d0,$e(a0)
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
	rts

WaitBlit:
	btst.b	#6,DMACONR(a6)
	bne.s	WaitBlit
	rts

	include	"part6/vars.s"

	include	"part6/sintab.s"

	include	"part6/copper.s"

	include	"part6/buffers.s"
