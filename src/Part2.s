*----------------------------------------------------------------------------
* Part2.s - the cube with something on every side
* Part 2: a weird cube. (TV-BOX)
*
* A cube with something running on every side: two starfields, two line vectors
* with hidden lines, "21" and the PHA logo as filled plane-vectors. A side is
* only calculated when it is visible, so there are never more than three
* at the same time. One frame !
*
* The cube itself is turned with real muls and 15 bit sinus so the edges don't
* shake. The stuff on the sides uses the multiplication table, nobody sees it.
*
* 3 planes interleaved:	plane 1 = stars, plane 2 = pyramids and stars
* 		plane 3 = the filled things and the edges of the cube
*----------------------------------------------------------------------------

	include	"hardware.i"

	org	$35500


Start:
	lea	CUSTOM,a6
	move.l	#$ffffffff,BLTAFWM(a6)
; clear all the screens
	bsr.w	BytSkarm
	lea	ScrollScr(pc),a0
	move.l	#$6110,d7
.clear
	clr.l	(a0)+
	subq.l	#1,d7
	bgt.s	.clear
; Make the multiplication table: 256*256 bytes, every byte is a*b/128 for a and
; b from -128 to 127. With coordinate*256 in a register and the other factor as
; displacement, one "move.b d8(a3,d0.w),d1" is a multiplication. 14 cycles !
	lea	MulTab,a1
	moveq	#-128,d0			; a = -128
	move.w	#255,d7
.mula
	moveq	#-128,d1
	move.w	#255,d6
.mulb
	move.b	d0,d2
	ext.w	d2
	muls.w	d1,d2
	lsr.w	#7,d2
	move.b	d2,(a1)+
	addq.w	#1,d1
	dbf	d6,.mulb
	addq.w	#1,d0
	dbf	d7,.mula
; table for y * 120
	lea	YTab(pc),a0
	move.w	#$10f,d7			; 272 rader
	moveq	#0,d0
.ytab
	move.w	d0,d1
	mulu.w	#120,d1
	move.w	d1,(a0)+
	addq.w	#1,d0
	dbf	d7,.ytab
	bsr.w	MakeStars
	move.l	#Copper,COP1LC(a6)
; 1. the cube comes from far away, 100 frames
	move.w	#99,d7
.in
	move.w	d7,-(sp)
	bsr.w	Scroller
	bsr.w	Kuben
	subi.w	#40,CubePos+4			; 40 closer
	cmpi.w	#83,(sp)			; the first 16 frames: tona upp
	blt.s	.ljus
	lea	Colours(pc),a1
	lea	CopCols(pc),a2
	move.w	(sp),d5
	subi.w	#83,d5
	neg.w	d5
	addi.w	#16,d5
	move.w	#4,d6
	move.w	#8,d7
	bsr.w	Fade
.ljus
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.in
; 2. look at the shaky starfield for a while
	move.w	#$30b,d7
.stars
	move.w	d7,-(sp)
	bsr.w	Scroller
	bsr.w	Kuben
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.stars
; 3. turn it 90 degrees around x
	move.w	#89,d7
.turn
	move.w	d7,-(sp)
	bsr.w	Scroller
	bsr.w	Kuben
	addq.w	#1,CubeAngle
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.turn
; 4. the line vector
	move.w	#$10d,d7
.line
	move.w	d7,-(sp)
	bsr.w	Scroller
	bsr.w	Kuben
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.line
; 5. turn it 90 degrees around z
	move.w	#89,d7
.turn2
	move.w	d7,-(sp)
	bsr.w	Scroller
	bsr.w	Kuben
	addq.w	#1,CubeAngle+4
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.turn2
; 6. PHA
	move.w	#$15d,d7
.pha
	move.w	d7,-(sp)
	bsr.w	Scroller
	bsr.w	Kuben
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.pha
; 7. spin it !!!!
	move.w	#$365,d7
.spin
	move.w	d7,-(sp)
	bsr.w	Scroller
	bsr.w	Kuben
	addq.w	#1,CubeAngle
	addq.w	#2,CubeAngle+2
	addq.w	#3,CubeAngle+4
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.spin
; 8. move it: x follows sin and the distance follows cos
	move.w	#$21b,d7
.move
	move.w	d7,-(sp)
	bsr.w	Scroller
	bsr.w	Kuben
	movem.w	MoveVinkel(pc),d0-d1
	addq.w	#3,d0
	addq.w	#3,d1
	bsr.w	Vinklar
	movem.w	d0-d1,MoveVinkel
	lea	SinTab15(pc),a0			; 15 bit sinus
	lea	$b4(a0),a1
	add.w	d0,d0
	add.w	d1,d1
	move.w	0(a0,d0.w),d2
	muls.w	#128,d2				; +- 128
	add.l	d2,d2
	swap	d2
	move.w	d2,CubePos			; x
	move.w	0(a1,d1.w),d1
	muls.w	#400,d1				; 400
	add.l	d1,d1
	swap	d1
	neg.w	d1
	addi.w	#400,d1				; closest = 0
	move.w	d1,CubePos+4			; distance
	addq.w	#1,CubeAngle
	addq.w	#2,CubeAngle+2
	addq.w	#3,CubeAngle+4
	cmpi.w	#16,(sp)			; the last 17 frames: tona ner
	bge.s	.ljus2
	lea	Colours(pc),a1
	lea	CopCols(pc),a2
	move.w	(sp),d5
	move.w	#4,d6
	move.w	#8,d7
	bsr.w	Fade
.ljus2
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.move
	rts

	include	"part2/vars1.s"

*============================================================================
* The scroller. 1 plane, 16 lines, 46 bytes wide.
*
* Every letter is written twice, 46 bytes apart, on two lines after each other. So
* the picture is always there to the right of the pointer, and it only has to
* move: bplcon1 for the pixels and the bitplane pointer for the words. The
* processor writes one letter every 16 pixels. That is all.
*
* In the text: 1,n = new speed n, 0 = start from the beginning.
*============================================================================
Scroller:
	move.w	Speed(pc),d1
	cmp.w	NewSpeed,d1			; speed up or slow down one step
	beq.s	.same
	bgt.s	.slower
	addq.w	#2,Speed
.slower
	subq.w	#1,Speed
.same
	move.w	ScrollX(pc),d0
	add.w	d1,d0
	cmp.w	#$170,d0			; one round = 46*8 pixels
	blt.s	.noround
	subi.w	#$170,d0
.noround
	move.w	d0,ScrollX
	move.b	d0,CopScroll+3			; both planes in bplcon1
	not.b	CopScroll+3
	lsr.w	#4,d0
	add.w	d0,d0				; bytes, even
	move.w	OldX(pc),d1
	move.w	d0,OldX
	cmp.w	d0,d1				; new letter ?
	beq.w	.nochar
	move.l	TextPtr(pc),a0
	move.b	(a0),d3				; next letter
	bne.s	.ok				; slut ? take it from the start
	move.l	#ScrollText,TextPtr
	move.b	ScrollText(pc),d3
.ok
	addq.l	#1,TextPtr
	cmp.b	#1,d3				; command ?
	bne.s	.char
	move.b	1(a0),d4
	ext.w	d4
	move.w	d4,NewSpeed
	addq.l	#2,TextPtr
	move.b	2(a0),d3
.char
	ext.w	d3
	add.w	d3,d3				; two bytes for each letter
	lea	ScrollFont-32*2(pc),a1		; the font begins with space
	add.w	d3,a1
	lea	ScrollScr(pc),a2
	add.w	d0,a2
; unrolled: 16 lines, 2 copies
	move.w	(a1),(a2)
	move.w	(a1),$2e(a2)
	move.w	$78(a1),$5c(a2)
	move.w	$78(a1),$8a(a2)
	move.w	$f0(a1),$b8(a2)
	move.w	$f0(a1),$e6(a2)
	move.w	$168(a1),$114(a2)
	move.w	$168(a1),$142(a2)
	move.w	$1e0(a1),$170(a2)
	move.w	$1e0(a1),$19e(a2)
	move.w	$258(a1),$1cc(a2)
	move.w	$258(a1),$1fa(a2)
	move.w	$2d0(a1),$228(a2)
	move.w	$2d0(a1),$256(a2)
	move.w	$348(a1),$284(a2)
	move.w	$348(a1),$2b2(a2)
	move.w	$3c0(a1),$2e0(a2)
	move.w	$3c0(a1),$30e(a2)
	move.w	$438(a1),$33c(a2)
	move.w	$438(a1),$36a(a2)
	move.w	$4b0(a1),$398(a2)
	move.w	$4b0(a1),$3c6(a2)
	move.w	$528(a1),$3f4(a2)
	move.w	$528(a1),$422(a2)
	move.w	$5a0(a1),$450(a2)
	move.w	$5a0(a1),$47e(a2)
	move.w	$618(a1),$4ac(a2)
	move.w	$618(a1),$4da(a2)
	move.w	$690(a1),$508(a2)
	move.w	$690(a1),$536(a2)
	move.w	$708(a1),$564(a2)
	move.w	$708(a1),$592(a2)
.nochar
	lea	ScrollScr(pc),a2
	lea	2(a2,d0.w),a2			; next word is the left edge
	move.l	a2,d0
	move.w	d0,CopTextLo+2
	swap	d0
	move.w	d0,CopTextHi+2
	rts

	include	"part2/scroll.s"

*============================================================================
* The cube.
*============================================================================
Kuben:
	move.l	Rensas(pc),a0
; only clear the box where the cube was two frames ago
	add.w	BoxPos(pc),a0
	bsr.w	WaitBlit
	move.l	a0,BLTDPT(a6)
	move.w	#$ffff,BLTADAT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	BoxMod(pc),BLTDMOD(a6)
	move.w	BoxSize(pc),BLTSIZE(a6)
	lea	CubeXYZ(pc),a1			; the 8 corners
	lea	CubeScr(pc),a2			; and where they end on the screen
	movem.w	CubeAngle(pc),d0-d2
	bsr.w	Vinklar				; 0-359
	movem.w	d0-d2,CubeAngle
	movem.w	CubePos(pc),d3-d5
	move.w	#8,d7
	bsr.w	Rotera
; three screens, so the box of this frame goes through a queue. (every second
; move here is for nothing, and the last one takes a word of the next table !)
	move.w	BoxPos+2,BoxPos
	move.w	BoxMod,BoxPos+2
	move.w	BoxMod+2,BoxMod
	move.w	BoxSize,BoxMod+2
	move.w	BoxSize+2,BoxSize
	move.w	SideEdges,BoxSize+2
; find the box around the cube
	lea	CubeScr(pc),a1
	movem.w	(a1)+,d3-d4
	move.w	d3,d5
	move.w	d4,d6
	move.w	#6,d7
.box
	movem.w	(a1)+,d0-d1
	cmp.w	d0,d3
	ble.s	.b1
	move.w	d0,d3
.b1
	cmp.w	d1,d4
	ble.s	.b2
	move.w	d1,d4
.b2
	cmp.w	d0,d5
	bge.s	.b3
	move.w	d0,d5
.b3
	cmp.w	d1,d6
	bge.s	.b4
	move.w	d1,d6
.b4
	dbf	d7,.box
	andi.w	#$fff0,d3			; whole words
	sub.w	d3,d5
	sub.w	d4,d6
	lsr.w	#4,d3
	add.w	d3,d3
	mulu.w	#120,d4
	add.w	d3,d4
	move.w	d4,BoxPos+2
	addq.w	#1,d6
	mulu.w	#3,d6				; 3 planes
	lsl.w	#6,d6
	lsr.w	#4,d5
	addq.w	#1,d5
	add.w	d5,d6
	move.w	d6,BoxSize+2
	add.w	d5,d5
	neg.w	d5
	addi.w	#40,d5
	move.w	d5,BoxMod+2
	lea	SideEdges(pc),a1		; which edges
	lea	EdgeTab(pc),a2			; edge -> corners
	lea	CubeScr(pc),a3
	lea	EdgeFlag(pc),a4			; edge visible ?
	lea	SideTab(pc),a5			; routine for each side
	move.w	#5,d7
.side
	movem.w	(a1),d0-d1
; take three corners, the cross product tells if we see it
	move.w	0(a2,d0.w),d4
	movem.w	0(a2,d1.w),d5-d6
	movem.w	0(a3,d5.w),d0-d1
	movem.w	0(a3,d6.w),d2-d3
	sub.w	0(a3,d4.w),d0
	sub.w	2(a3,d4.w),d1
	sub.w	0(a3,d4.w),d2
	sub.w	2(a3,d4.w),d3
	muls.w	d0,d3
	muls.w	d1,d2
	sub.l	d2,d3
	bge.s	.hidden				; no, it is on the back
; the four edges of a visible side must be drawn
	movem.w	(a1),d0-d3
	lsr.w	#1,d0
	lsr.w	#1,d1
	lsr.w	#1,d2
	lsr.w	#1,d3
	move.w	#-1,0(a4,d0.w)
	move.w	#-1,0(a4,d1.w)
	move.w	#-1,0(a4,d2.w)
	move.w	#-1,0(a4,d3.w)
; and what is on it
	move.l	(a5),a0
	movem.l	d7/a1-a5,-(sp)
	jsr	(a0)
	movem.l	(sp)+,d7/a1-a5
.hidden
	addq.w	#8,a1
	addq.w	#4,a5
	dbf	d7,.side
; the edges, only once even if two sides want it
	bsr.w	WaitBlit
	move.w	#$78,BLTCMOD(a6)
	move.w	#$78,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	lea	EdgeFlag(pc),a1
	lea	EdgeTab(pc),a2
	lea	CubeScr(pc),a3
	move.l	Ritas(pc),a4
	add.w	#80,a4				; plane 3
	lea	Octant(pc),a5
	move.w	#11,d7				; 12 edges
.edge
	tst.w	(a1)+
	beq.w	.next
	clr.w	-2(a1)				; till nästa gång
	movem.w	(a2),d1-d2
	movem.w	0(a3,d1.w),d0-d1
	movem.w	0(a3,d2.w),d2-d3
; draw a line with the blitter. First find the octant
	moveq	#0,d4
	sub.w	d1,d3
	bge.s	.l1				; dy < 0 ?
	neg.w	d3
.l1
	roxl.b	#1,d4				; first bit of the octant
	sub.w	d0,d2
	bge.s	.l2				; dx < 0 ?
	neg.w	d2
.l2
	roxl.b	#1,d4
	move.w	d3,d6
	sub.w	d2,d6				; dx < dy ?
	bge.s	.l3
	exg	d2,d3				; put the largest one in d3
.l3
	roxl.b	#1,d4
	move.b	0(a5,d4.w),d4			; blitcon1 for this octant
	add.w	d2,d2				; 2 * smallest
	muls.w	#120,d1
	move.w	d0,d6
	lsr.w	#3,d6
	add.w	d1,d6
	lea	0(a4,d6.w),a0
	andi.w	#$f,d0
	ror.w	#4,d0
	ori.w	#$bfa,d0
.wblit
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit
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
	move.l	a0,BLTCPT(a6)
	move.l	a0,BLTDPT(a6)
	lsl.w	#6,d3
	addi.w	#66,d3
	move.w	d3,BLTSIZE(a6)
.next
	addq.w	#4,a2
	dbf	d7,.edge
	rts

	include	"part2/cube.s"

*============================================================================
* A pyramid with hidden lines, turning on its own on one side of the cube.
*
* Turn the pyramid, make perspective, and use the 2d result as 3d points on the
* side of the cube (z = 60). Then turn all this together with the cube. So it is
* a flat picture of a 3d object, like on a tv.
*============================================================================
Pyramid1:
	lea	Pyr1XYZ(pc),a1
	lea	Pyr1Side(pc),a2
	movem.w	Pyr1Angle(pc),d0-d2
	addq.w	#3,d0				; own angles
	addq.w	#1,d1
	addq.w	#2,d2
	bsr.w	Vinklar
	movem.w	d0-d2,Pyr1Angle
	move.w	#60,d4				; this side of the cube
	move.w	#5,d7				; 5 points
	bsr.w	RoteraPlatt
	lea	Pyr1Side(pc),a1
	lea	Pyr1Scr(pc),a2
	movem.w	CubeAngle(pc),d0-d2
	movem.w	CubePos(pc),d3-d5
	move.w	#5,d7
	bsr.w	Rotera
	bsr.w	WaitBlit
	move.w	#$78,BLTCMOD(a6)
	move.w	#$78,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	clr.w	Pyr1Count			; no lines yet
	lea	Pyr1Faces(pc),a0		; the faces
	lea	Pyr1Scr(pc),a1
	move.l	Ritas(pc),a4
	add.w	#40,a4				; plane 2
	lea	Pyr1Octant(pc),a5
	move.w	#4,d7				; 5 faces
.face
	movem.w	(a0),d4-d6
	movem.w	0(a1,d5.w),d0-d1
	movem.w	0(a1,d6.w),d2-d3
; hidden ?
	sub.w	0(a1,d4.w),d0
	sub.w	2(a1,d4.w),d1
	sub.w	0(a1,d4.w),d2
	sub.w	2(a1,d4.w),d3
	muls.w	d0,d3
	muls.w	d1,d2
	sub.l	d2,d3
	bge.w	.skipface
.line
	movem.w	(a0)+,d1-d2
; is this line already drawn ? either way round
	lea	Pyr1Drawn(pc),a2
	move.w	Pyr1Count(pc),d0
	subq.w	#1,d0
	blt.s	.new
.search
	movem.w	(a2)+,d3-d4
	cmp.w	d3,d1
	bne.s	.other
	cmp.w	d4,d2
	beq.w	.drawn
.other
	exg	d3,d4
	cmp.w	d3,d1
	bne.w	.no
	cmp.w	d4,d2
	beq.w	.drawn
.no
	dbf	d0,.search
.new
	movem.w	d1-d2,(a2)
	addq.w	#1,Pyr1Count			; remember it
	movem.w	0(a1,d1.w),d0-d1
	movem.w	0(a1,d2.w),d2-d3
; draw a line with the blitter. First find the octant
	moveq	#0,d4
	sub.w	d1,d3
	bge.s	.l1				; dy < 0 ?
	neg.w	d3
.l1
	roxl.b	#1,d4				; first bit of the octant
	sub.w	d0,d2
	bge.s	.l2				; dx < 0 ?
	neg.w	d2
.l2
	roxl.b	#1,d4
	move.w	d3,d6
	sub.w	d2,d6				; dx < dy ?
	bge.s	.l3
	exg	d2,d3				; put the largest one in d3
.l3
	roxl.b	#1,d4
	move.b	0(a5,d4.w),d4			; blitcon1 for this octant
	add.w	d2,d2				; 2 * smallest
	muls.w	#120,d1
	move.w	d0,d6
	lsr.w	#3,d6
	add.w	d1,d6
	lea	0(a4,d6.w),a3
	andi.w	#$f,d0
	ror.w	#4,d0
	ori.w	#$bfa,d0
.wblit
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit
	move.w	d2,BLTBMOD(a6)
	sub.w	d3,d2
	bge.s	.l4
	ori.b	#$40,d4
.l4
	move.w	d2,d1
	move.w	d1,BLTAPTL(a6)
	sub.w	d3,d2
	move.w	d2,BLTAMOD(a6)
	move.w	d0,BLTCON0(a6)
	move.w	d4,BLTCON1(a6)
	move.l	a3,BLTCPT(a6)
	move.l	a3,BLTDPT(a6)
	lsl.w	#6,d3
	addi.w	#66,d3
	move.w	d3,BLTSIZE(a6)
; the same line in plane 3 too
	add.w	#40,a3
.wblit2
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit2
	move.w	d1,BLTAPTL(a6)
	move.w	d0,BLTCON0(a6)
	move.w	d4,BLTCON1(a6)
	move.l	a3,BLTCPT(a6)
	move.l	a3,BLTDPT(a6)
	move.w	d3,BLTSIZE(a6)
.drawn
	tst.w	(a0)
	bge.w	.line
.skipface
	tst.w	(a0)+
	bge.s	.skipface
	dbf	d7,.face
	rts

	include	"part2/pyramid1.s"

*----------------------------------------------------------------------------
* The second pyramid, on the opposite side (z = -60). Here i don't check if a line
* is drawn before, it takes the same time.
*----------------------------------------------------------------------------
Pyramid2:
	lea	Pyr2XYZ(pc),a1
	lea	Pyr2Side(pc),a2
	movem.w	Pyr2Angle(pc),d0-d2
	addq.w	#1,d0
	addq.w	#3,d1
	addq.w	#2,d2
	bsr.w	Vinklar
	movem.w	d0-d2,Pyr2Angle
	move.w	#-60,d4				; -60
	move.w	#5,d7
	bsr.w	RoteraPlatt
	lea	Pyr2Side(pc),a1
	lea	Pyr2Scr(pc),a2
	movem.w	CubeAngle(pc),d0-d2
	movem.w	CubePos(pc),d3-d5
	move.w	#5,d7
	bsr.w	Rotera
	bsr.w	WaitBlit
	move.w	#$78,BLTCMOD(a6)
	move.w	#$78,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	lea	Pyr2Faces(pc),a0
	lea	Pyr2Scr(pc),a1
	lea	Pyr2Side(pc),a2
	move.l	Ritas(pc),a4
	add.w	#40,a4
	lea	Pyr2Octant(pc),a5
	move.w	#4,d7
.face
	movem.w	(a0),d4-d6
	movem.w	0(a1,d5.w),d0-d1
	movem.w	0(a1,d6.w),d2-d3
	sub.w	0(a1,d4.w),d0
	sub.w	2(a1,d4.w),d1
	sub.w	0(a1,d4.w),d2
	sub.w	2(a1,d4.w),d3
	muls.w	d0,d3
	muls.w	d1,d2
	sub.l	d2,d3
	ble.w	.skipface			; other direction, this side is seen from behind
.line
	movem.w	(a0)+,d1-d2
	movem.w	0(a1,d1.w),d0-d1
	movem.w	0(a1,d2.w),d2-d3
; draw a line with the blitter. First find the octant
	moveq	#0,d4
	sub.w	d1,d3
	bge.s	.l1				; dy < 0 ?
	neg.w	d3
.l1
	roxl.b	#1,d4				; first bit of the octant
	sub.w	d0,d2
	bge.s	.l2				; dx < 0 ?
	neg.w	d2
.l2
	roxl.b	#1,d4
	move.w	d3,d6
	sub.w	d2,d6				; dx < dy ?
	bge.s	.l3
	exg	d2,d3				; put the largest one in d3
.l3
	roxl.b	#1,d4
	move.b	0(a5,d4.w),d4			; blitcon1 for this octant
	add.w	d2,d2				; 2 * smallest
	muls.w	#120,d1
	move.w	d0,d6
	lsr.w	#3,d6
	add.w	d1,d6
	lea	0(a4,d6.w),a3
	andi.w	#$f,d0
	ror.w	#4,d0
	ori.w	#$bfa,d0
.wblit
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit
	move.w	d2,BLTBMOD(a6)
	sub.w	d3,d2
	bge.s	.l4
	ori.b	#$40,d4
.l4
	move.w	d2,d1
	move.w	d1,BLTAPTL(a6)
	sub.w	d3,d2
	move.w	d2,BLTAMOD(a6)
	move.w	d0,BLTCON0(a6)
	move.w	d4,BLTCON1(a6)
	move.l	a3,BLTCPT(a6)
	move.l	a3,BLTDPT(a6)
	lsl.w	#6,d3
	addi.w	#66,d3
	move.w	d3,BLTSIZE(a6)
	add.w	#40,a3
.wblit2
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit2
	move.w	d1,BLTAPTL(a6)
	move.w	d0,BLTCON0(a6)
	move.w	d4,BLTCON1(a6)
	move.l	a3,BLTCPT(a6)
	move.l	a3,BLTDPT(a6)
	move.w	d3,BLTSIZE(a6)
	tst.w	(a0)
	bge.w	.line
.skipface
	tst.w	(a0)+
	bge.s	.skipface
	dbf	d7,.face
	rts

	include	"part2/pyramid2.s"

*============================================================================
* "21" as a filled plane-vector. Turned in its own plane first, then with the
* cube, drawn with xor lines and filled by the blitter.
*============================================================================
TjugoEtt:
	lea	To21Side(pc),a1
	lea	To21Scr(pc),a2
	movem.w	CubeAngle(pc),d0-d2
	movem.w	CubePos(pc),d3-d5
	move.w	#18,d7
	bsr.w	RoteraSnabb			; turn last frames points, nobody notices...
; turn it 3 degrees in the plane for the next frame
	move.w	To21Angle(pc),d0
	addq.w	#3,d0
	cmp.w	#360,d0
	blt.s	.ok
	subi.w	#360,d0
.ok
	move.w	d0,To21Angle
	add.w	d0,d0
	lea	SinTab15(pc),a1
	lea	$b4(a1),a2
	move.w	0(a2,d0.w),d5
	move.w	0(a1,d0.w),d6
	lea	To21XYZ(pc),a3
	lea	To21Side(pc),a4
	move.w	#17,d7				; 18 points
.rot
	movem.w	(a3)+,d0-d2
	move.w	d5,d3
	move.w	d6,d4
	muls.w	d1,d4
	muls.w	d3,d1
	muls.w	d2,d3
	muls.w	d6,d2
	sub.l	d2,d1
	add.l	d1,d1
	swap	d1
	add.l	d4,d3
	add.l	d3,d3
	swap	d3
	move.w	d3,d2
	lsl.w	#8,d0				; *256 for the table
	lsl.w	#8,d1
	lsl.w	#8,d2
	movem.w	d0-d2,(a4)
	addq.w	#6,a4
	dbf	d7,.rot
; box around it
	lea	To21Scr(pc),a1
	movem.w	(a1)+,d3-d4
	move.w	d3,d5
	move.w	d4,d6
	move.w	#16,d7
.box
	movem.w	(a1)+,d0-d1
	cmp.w	d0,d3
	ble.s	.b1
	move.w	d0,d3
.b1
	cmp.w	d1,d4
	ble.s	.b2
	move.w	d1,d4
.b2
	cmp.w	d0,d5
	bge.s	.b3
	move.w	d0,d5
.b3
	cmp.w	d1,d6
	bge.s	.b4
	move.w	d1,d6
.b4
	dbf	d7,.box
	andi.w	#$fff0,d3
	andi.w	#$fff0,d5
	neg.w	d3
	subq.w	#1,d4
	neg.w	d4
	add.w	d5,d3
	add.w	d6,d4
	mulu.w	#120,d6
	lsr.w	#3,d5
	add.w	d5,d6
	move.w	d6,To21Pos
	lsr.w	#3,d3
	addq.w	#1,d3
	lsl.w	#6,d4
	add.w	d3,d4
	move.w	d4,To21Size
	add.w	d3,d3
	neg.w	d3
	addi.w	#120,d3
	move.w	d3,To21Mod
	bsr.w	WaitBlit
	move.w	#$78,BLTCMOD(a6)
	move.w	#$78,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
; lines for the fill
	lea	To21Lines(pc),a0
	lea	To21Scr(pc),a1
	move.l	Ritas(pc),a2
	add.w	#80,a2
	lea	YTab(pc),a4
	lea	To21Octant(pc),a5
	move.w	#17,d7				; 18 lines
.line
	movem.w	(a0)+,d1-d2
	movem.w	0(a1,d1.w),d0-d1
	movem.w	0(a1,d2.w),d2-d3
	cmp.w	d1,d3				; always draw downwards
	bgt.s	.down
	exg	d0,d2
	exg	d1,d3
.down
	moveq	#0,d4
	sub.w	d1,d3				; one line shorter, or the fill gets holes
	subq.w	#1,d3
	blt.s	.next				; horizontal, skip it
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
	move.w	0(a4,d1.w),d1
	move.w	d0,d6
	lsr.w	#3,d6
	add.w	d1,d6
	lea	0(a2,d6.w),a3
	andi.w	#$f,d0
	ror.w	#4,d0
	ori.w	#$b5a,d0			; minterm $5a = xor
.wblit
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit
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
	move.l	a3,BLTCPT(a6)
	move.l	a3,BLTDPT(a6)
	lsl.w	#6,d3
	addi.w	#66,d3
	move.w	d3,BLTSIZE(a6)
.next
	dbf	d7,.line
; fill from the lower right corner
	add.w	To21Pos(pc),a2
	bsr.w	WaitBlit
	move.l	a2,BLTAPT(a6)
	move.l	a2,BLTDPT(a6)
	move.l	#$9f00012,BLTCON0(a6)		; A->D, exclusive fill, backwards
	move.w	To21Mod(pc),BLTAMOD(a6)
	move.w	To21Mod(pc),BLTDMOD(a6)
	move.w	To21Size(pc),BLTSIZE(a6)
	rts

	include	"part2/21.s"

*============================================================================
* The PHA logo, the same way.
*============================================================================
PhaLogo:
	lea	PhaSide(pc),a1
	lea	PhaScr(pc),a2
	movem.w	CubeAngle(pc),d0-d2
	movem.w	CubePos(pc),d3-d5
	move.w	#23,d7
	bsr.w	RoteraSnabb
	move.w	PhaAngle(pc),d0
	addq.w	#3,d0				; 3 degrees
	cmp.w	#360,d0
	blt.s	.ok
	subi.w	#360,d0
.ok
	move.w	d0,PhaAngle
	add.w	d0,d0
	lea	SinTab15(pc),a1
	lea	$b4(a1),a2
	move.w	0(a2,d0.w),d5
	move.w	0(a1,d0.w),d6
	lea	PhaXYZ(pc),a3
	lea	PhaSide(pc),a4
	move.w	#22,d7				; 23 points
.rot
	movem.w	(a3)+,d0-d2
	move.w	d5,d3
	move.w	d6,d4
	muls.w	d1,d4
	muls.w	d3,d1
	muls.w	d2,d3
	muls.w	d6,d2
	sub.l	d2,d1
	add.l	d1,d1
	swap	d1
	add.l	d4,d3
	add.l	d3,d3
	swap	d3
	move.w	d3,d2
	lsl.w	#8,d0
	lsl.w	#8,d1
	lsl.w	#8,d2
	movem.w	d0-d2,(a4)
	addq.w	#6,a4
	dbf	d7,.rot
	lea	PhaScr(pc),a1
	movem.w	(a1)+,d3-d4
	move.w	d3,d5
	move.w	d4,d6
	move.w	#21,d7
.box
	movem.w	(a1)+,d0-d1
	cmp.w	d0,d3
	ble.s	.b1
	move.w	d0,d3
.b1
	cmp.w	d1,d4
	ble.s	.b2
	move.w	d1,d4
.b2
	cmp.w	d0,d5
	bge.s	.b3
	move.w	d0,d5
.b3
	cmp.w	d1,d6
	bge.s	.b4
	move.w	d1,d6
.b4
	dbf	d7,.box
	andi.w	#$fff0,d3
	andi.w	#$fff0,d5
	neg.w	d3
	subq.w	#1,d4
	neg.w	d4
	add.w	d5,d3
	add.w	d6,d4
	mulu.w	#120,d6
	lsr.w	#3,d5
	add.w	d5,d6
	move.w	d6,PhaPos
	lsr.w	#3,d3
	addq.w	#1,d3
	lsl.w	#6,d4
	add.w	d3,d4
	move.w	d4,PhaSize
	add.w	d3,d3
	neg.w	d3
	addi.w	#120,d3
	move.w	d3,PhaMod
	bsr.w	WaitBlit
	move.w	#$78,BLTCMOD(a6)
	move.w	#$78,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	lea	PhaLines(pc),a0
	lea	PhaScr(pc),a1
	move.l	Ritas(pc),a2
	add.w	#80,a2
	lea	YTab(pc),a4
	lea	PhaOctant(pc),a5
	move.w	#22,d7				; 23 lines
.line
	movem.w	(a0)+,d1-d2
	movem.w	0(a1,d1.w),d0-d1
	movem.w	0(a1,d2.w),d2-d3
	cmp.w	d1,d3
	bgt.s	.down
	exg	d0,d2
	exg	d1,d3
.down
	moveq	#0,d4
	sub.w	d1,d3
	subq.w	#1,d3
	blt.s	.next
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
	move.w	0(a4,d1.w),d1
	move.w	d0,d6
	lsr.w	#3,d6
	add.w	d1,d6
	lea	0(a2,d6.w),a3
	andi.w	#$f,d0
	ror.w	#4,d0
	ori.w	#$b5a,d0
.wblit
	btst.b	#6,DMACONR(a6)
	bne.s	.wblit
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
	move.l	a3,BLTCPT(a6)
	move.l	a3,BLTDPT(a6)
	lsl.w	#6,d3
	addi.w	#66,d3
	move.w	d3,BLTSIZE(a6)
.next
	dbf	d7,.line
; fylla
	add.w	PhaPos(pc),a2
	bsr.w	WaitBlit
	move.l	a2,BLTAPT(a6)
	move.l	a2,BLTDPT(a6)
	move.l	#$9f00012,BLTCON0(a6)		; channels AD, D=A
	move.w	PhaMod(pc),BLTAMOD(a6)
	move.w	PhaMod(pc),BLTDMOD(a6)
	move.w	PhaSize(pc),BLTSIZE(a6)
	rts

	include	"part2/pha.s"

*----------------------------------------------------------------------------
* 35 random stars for each of the two starfields: x, y, the side and the speed.
* (yes the seed is my crypt key)
*----------------------------------------------------------------------------
MakeStars:
	move.l	#$72122802,d0
	bsr.w	RndInit
	lea	Stars1XYZ(pc),a1
	move.w	#34,d7
.loop
	move.w	#120,d0
	bsr.w	Rnd
	subi.w	#60,d0
	lsl.w	#8,d0
	move.w	d0,(a1)+
	move.w	#120,d0
	bsr.w	Rnd
	subi.w	#60,d0
	lsl.w	#8,d0
	move.w	d0,(a1)+
	move.w	#$c400,(a1)+			; -60 = side of the cube
	move.w	#3,d0				; speed 1-3, also the colour
	bsr.w	Rnd
	addq.w	#1,d0
	lsl.w	#8,d0
	move.w	d0,(a1)+
	dbf	d7,.loop
	lea	Stars2XYZ(pc),a1
	move.w	#34,d7
.loop2
	move.w	#120,d0
	bsr.w	Rnd
	subi.w	#60,d0
	lsl.w	#8,d0
	move.w	d0,(a1)+
	move.w	#120,d0
	bsr.w	Rnd
	subi.w	#60,d0
	lsl.w	#8,d0
	move.w	d0,(a1)+
	move.w	#$3c00,(a1)+			; +60
	move.w	#3,d0
	bsr.w	Rnd
	addq.w	#1,d0
	lsl.w	#8,d0
	move.w	d0,(a1)+
	dbf	d7,.loop2
	rts

*============================================================================
* Two starfields on two sides. The routine is there twice because it modifies
* itself. The stars move sideways and are turned with the cube.
*============================================================================
Stars1:
	lea	Stars1XYZ(pc),a1
	movem.w	CubeAngle(pc),d0-d2
	movem.w	CubePos(pc),d3-d5
	move.w	#35,d7
	movem.w	d3-d5,-(sp)
	lea	MulMid,a3			; middle of the table
	lea	SinTab(pc),a4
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
	move.b	1(a5),Star1XX
	move.b	3(a5),Star1YX
	move.b	5(a5),Star1ZX
	move.b	7(a5),Star1XY
	move.b	9(a5),Star1YY
	move.b	$b(a5),Star1ZY
	move.b	$d(a5),Star1XZ
	move.b	$f(a5),Star1YZ
	move.b	$11(a5),Star1ZZ
	move.l	Ritas(pc),a0
	lea	YTab(pc),a2
	movem.w	(sp)+,a4-a6
	move.w	#300,d6
	add.w	d6,a6
	subq.w	#1,d7
.star
	movem.w	(a1)+,d0-d2
Star1XX	equ	*+3				; matrix
	move.b	0(a3,d0.w),d3
Star1YX	equ	*+3				; matrix
	move.b	0(a3,d1.w),d4
Star1ZX	equ	*+3				; matrix
	move.b	0(a3,d2.w),d5
	ext.w	d3
	ext.w	d4
	ext.w	d5
	add.w	d5,d4
	add.w	d4,d3
Star1XY	equ	*+3				; matrix
	move.b	0(a3,d0.w),d4
Star1YY	equ	*+3				; matrix
	move.b	0(a3,d1.w),d5
	ext.w	d4
	ext.w	d5
	add.w	d5,d4
Star1ZY	equ	*+3				; matrix
	move.b	0(a3,d2.w),d5
	ext.w	d5
	add.w	d5,d4
Star1XZ	equ	*+3				; matrix
	move.b	0(a3,d0.w),d5
Star1YZ	equ	*+3				; matrix
	move.b	0(a3,d1.w),d0
Star1ZZ	equ	*+3				; matrix
	move.b	0(a3,d2.w),d1
	ext.w	d0
	ext.w	d1
	ext.w	d5
	add.w	d0,d1
	add.w	d1,d5
	add.w	a4,d3
	add.w	a5,d4
	add.w	a6,d5
	muls.w	d6,d3				; perspective
	muls.w	d6,d4
	divs.w	d5,d3
	divs.w	d5,d4
	addi.w	#160,d3
	addi.w	#117,d4
	move.w	d3,d5
	lsr.w	#3,d3
	add.w	d4,d4
	move.w	0(a2,d4.w),d4
	add.w	d3,d4
	not.b	d5
	move.w	(a1)+,d0			; speed = colour, bits 8-10
	btst.l	#8,d0
	beq.s	.p2
	bset.b	d5,0(a0,d4.w)
.p2
	btst.l	#9,d0
	beq.s	.p3
	bset.b	d5,$28(a0,d4.w)
.p3
	btst.l	#10,d0
	beq.s	.move
	bset.b	d5,$50(a0,d4.w)
.move
	add.w	d0,-8(a1)			; x = x + speed
	cmpi.w	#$3c00,-8(a1)
	blt.s	.next
	subi.w	#$7800,-8(a1)			; from +60 to -60
.next
	dbf	d7,.star
	lea	CUSTOM,a6
	rts

	include	"part2/stars1.s"

Stars2:
	lea	Stars2XYZ(pc),a1
	movem.w	CubeAngle(pc),d0-d2
	movem.w	CubePos(pc),d3-d5
	move.w	#35,d7
	movem.w	d3-d5,-(sp)
	lea	MulMid,a3
	lea	SinTab(pc),a4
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
	move.b	1(a5),Star2XX
	move.b	3(a5),Star2YX
	move.b	5(a5),Star2ZX
	move.b	7(a5),Star2XY
	move.b	9(a5),Star2YY
	move.b	$b(a5),Star2ZY
	move.b	$d(a5),Star2XZ
	move.b	$f(a5),Star2YZ
	move.b	$11(a5),Star2ZZ
	move.l	Ritas(pc),a0
	lea	YTab(pc),a2
	movem.w	(sp)+,a4-a6
	move.w	#300,d6
	add.w	d6,a6
	subq.w	#1,d7
.loop
	movem.w	(a1)+,d0-d2
Star2XX	equ	*+3				; matrix
	move.b	0(a3,d0.w),d3
Star2YX	equ	*+3				; matrix
	move.b	0(a3,d1.w),d4
Star2ZX	equ	*+3				; matrix
	move.b	0(a3,d2.w),d5
	ext.w	d3
	ext.w	d4
	ext.w	d5
	add.w	d5,d4
	add.w	d4,d3
Star2XY	equ	*+3				; matrix
	move.b	0(a3,d0.w),d4
Star2YY	equ	*+3				; matrix
	move.b	0(a3,d1.w),d5
	ext.w	d4
	ext.w	d5
	add.w	d5,d4
Star2ZY	equ	*+3				; matrix
	move.b	0(a3,d2.w),d5
	ext.w	d5
	add.w	d5,d4
Star2XZ	equ	*+3				; matrix
	move.b	0(a3,d0.w),d5
Star2YZ	equ	*+3				; matrix
	move.b	0(a3,d1.w),d0
Star2ZZ	equ	*+3				; matrix
	move.b	0(a3,d2.w),d1
	ext.w	d0
	ext.w	d1
	ext.w	d5
	add.w	d0,d1
	add.w	d1,d5
	add.w	a4,d3
	add.w	a5,d4
	add.w	a6,d5
	muls.w	d6,d3
	muls.w	d6,d4
	divs.w	d5,d3
	divs.w	d5,d4
	addi.w	#160,d3
	addi.w	#117,d4
	move.w	d3,d5
	lsr.w	#3,d3
	add.w	d4,d4
	move.w	0(a2,d4.w),d4
	add.w	d3,d4
	not.b	d5
	move.w	(a1)+,d0
	btst.l	#8,d0
	beq.s	.skip
	bset.b	d5,0(a0,d4.w)
.skip
	btst.l	#9,d0
	beq.s	.skip2
	bset.b	d5,$28(a0,d4.w)
.skip2
	btst.l	#10,d0
	beq.s	.skip3
	bset.b	d5,$50(a0,d4.w)
.skip3
	add.w	d0,-8(a1)
	cmpi.w	#$3c00,-8(a1)
	blt.s	.skip4
	subi.w	#$7800,-8(a1)
.skip4
	dbf	d7,.loop
	lea	CUSTOM,a6
	rts

	include	"part2/stars2.s"

*============================================================================
* Turn d7 points and make perspective, the exact way.
*
* a1 = points x,y,z	a2 = screen coordinates x,y
* d0-d2 = angles		d3-d5 = position of the middle
*============================================================================
Rotera:
	movem.w	d3-d5,-(sp)
	lea	SinTab15(pc),a4			; 15 bit sinus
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
	lea	Matris(pc),a3
	move.w	2(a0),$e(a3)
	neg.w	2(a0)
	move.w	4(a0),(a3)
	clr.w	2(a3)
	move.w	(a0),8(a3)
	move.w	6(a0),d0
	muls.w	2(a0),d0
	add.l	d0,d0				; *2, upper word = sin and cos are 15 bits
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
; now turn it around z too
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
	move.w	#300,d6				; distance to the eye
	add.w	d6,a6
	subq.w	#1,d7
.point
	movem.w	(a1),d0-d2			; 9 muls for each point...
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
	muls.w	d6,d0				; perspective
	muls.w	d6,d1
	divs.w	d2,d0
	divs.w	d2,d1
	addi.w	#160,d0				; middle of the screen
	addi.w	#117,d1
	move.w	d0,(a2)+
	move.w	d1,(a2)+
	dbf	d7,.point
	lea	CUSTOM,a6
	rts

*----------------------------------------------------------------------------
* The same for a small object on a side of the cube. The result is 3d points again:
* x and z come from the perspective, y is always d4.
*----------------------------------------------------------------------------
RoteraPlatt:
	movem.w	d4,-(sp)
	lea	SinTab15(pc),a4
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
	lea	Matris(pc),a3
	move.w	2(a0),$e(a3)
	neg.w	2(a0)
	move.w	4(a0),(a3)
	clr.w	2(a3)
	move.w	(a0),8(a3)
	move.w	6(a0),d0
	muls.w	2(a0),d0
	add.l	d0,d0				; *2, upper word = sin and cos are 15 bits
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
; now turn it around z too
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
	movem.w	(sp)+,a4
	move.w	#300,d6
	move.w	d6,a5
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
	add.w	a5,d1
	muls.w	d6,d0
	muls.w	d6,d2
	divs.w	d1,d0
	divs.w	d1,d2
	move.w	d0,(a2)+
	move.w	a4,(a2)+
	move.w	d2,(a2)+
	dbf	d7,.point
	lea	CUSTOM,a6
	rts

*----------------------------------------------------------------------------
* And the fast way for things that nobody looks so close at: all matrix values are
* written into the code as displacements in the multiplication table.
*----------------------------------------------------------------------------
RoteraSnabb:
	movem.w	d3-d5,-(sp)
	lea	MulMid,a3
	lea	SinTab(pc),a4			; 7 bit sinus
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
	move.b	1(a5),RotXX
	move.b	3(a5),RotYX
	move.b	5(a5),RotZX
	move.b	7(a5),RotXY
	move.b	9(a5),RotYY
	move.b	$b(a5),RotZY
	move.b	$d(a5),RotXZ
	move.b	$f(a5),RotYZ
	move.b	$11(a5),RotZZ
	movem.w	(sp)+,a4-a6
	move.w	#300,d6
	add.w	d6,a6
	subq.w	#1,d7
.point
	movem.w	(a1)+,d0-d2
RotXX	equ	*+3				; matrix
	move.b	0(a3,d0.w),d3
RotYX	equ	*+3				; matrix
	move.b	0(a3,d1.w),d4
RotZX	equ	*+3				; matrix
	move.b	0(a3,d2.w),d5
	ext.w	d3
	ext.w	d4
	ext.w	d5
	add.w	d5,d4
	add.w	d4,d3
RotXY	equ	*+3				; matrix
	move.b	0(a3,d0.w),d4
RotYY	equ	*+3				; matrix
	move.b	0(a3,d1.w),d5
	ext.w	d4
	ext.w	d5
	add.w	d5,d4
RotZY	equ	*+3				; matrix
	move.b	0(a3,d2.w),d5
	ext.w	d5
	add.w	d5,d4
RotXZ	equ	*+3				; matrix
	move.b	0(a3,d0.w),d5
RotYZ	equ	*+3				; matrix
	move.b	0(a3,d1.w),d0
RotZZ	equ	*+3				; matrix
	move.b	0(a3,d2.w),d1
	ext.w	d0
	ext.w	d1
	ext.w	d5
	add.w	d0,d1
	add.w	d1,d5
	add.w	a4,d3
	add.w	a5,d4
	add.w	a6,d5
	muls.w	d6,d3
	muls.w	d6,d4
	divs.w	d5,d3
	divs.w	d5,d4
	addi.w	#160,d3
	addi.w	#117,d4
	move.w	d3,(a2)+
	move.w	d4,(a2)+
	dbf	d7,.point
	lea	CUSTOM,a6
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
* Next screen: show the one we have drawn and take a clean one. 3 screens.
*----------------------------------------------------------------------------
BytSkarm:
	bsr.w	WaitVBL
	move.l	Ritas(pc),d0
	move.l	Rensas(pc),Ritas
	move.l	Visas(pc),Rensas
	move.l	d0,Visas
	lea	CopPlanes(pc),a0		; planes are interleaved, 40 bytes apart
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addi.l	#40,d0
	swap	d0
	move.w	d0,$a(a0)
	swap	d0
	move.w	d0,$e(a0)
	addi.l	#40,d0
	swap	d0
	move.w	d0,$12(a0)
	swap	d0
	move.w	d0,$16(a0)
	rts

*----------------------------------------------------------------------------
* Random numbers. RndInit sets the seed (d1 is never set before the call...),
* Rnd gives a number 0 to d0-1 in d0.
*----------------------------------------------------------------------------
RndInit:
	add.l	d0,d1
	movem.l	d0-d1,RndSeed

RndNext:
	movem.l	d2-d3,-(sp)
	movem.l	RndSeed,d0-d1
	andi.b	#$e,d0				; odd things happen without this
	ori.b	#$20,d0
	move.l	d0,d2
	move.l	d1,d3
	add.l	d2,d2
	addx.l	d3,d3
	add.l	d2,d0
	addx.l	d3,d1
	swap	d3
	swap	d2
	move.w	d2,d3
	clr.w	d2
	add.l	d2,d0
	addx.l	d3,d1
	movem.l	d0-d1,RndSeed
	move.l	d1,d0
	movem.l	(sp)+,d2-d3
	rts

Rnd:
	movem.l	d1-d7,-(sp)
	move.w	d2,-(sp)
	move.w	d0,d2				; 0 ? then never mind
	beq.s	.zero
	bsr.s	RndNext
	clr.w	d0
	swap	d0				; upper word / d0, take the rest
	divu.w	d2,d0
	clr.w	d0
	swap	d0
.zero
	move.w	(sp)+,d2
	movem.l	(sp)+,d1-d7
	rts

	include	"part2/rndseed.s"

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

*----------------------------------------------------------------------------
* Vänta på rad $136 och sen $137. One frame, not more.
*----------------------------------------------------------------------------
WaitVBL:
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmp.l	#$13600,d0
	bne.s	WaitVBL
.next
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmp.l	#$13700,d0
	bne.s	.next
	rts

WaitBlit:
	btst.b	#6,DMACONR(a6)
	bne.s	WaitBlit
	rts

	include	"part2/vars.s"

	include	"part2/sintab.s"

	include	"part2/copper.s"
ScrollFont:					; 60 letters, from space
	incbin	"gfx/part2_scrollfont_960x16x1.raw"	; 1920 bytes

	include	"part2/buffers.s"
