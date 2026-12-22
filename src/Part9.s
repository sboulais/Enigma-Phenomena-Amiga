*----------------------------------------------------------------------------
* Part9.s - raytraced HAM animation
* Part 9: the raytraced fractal.
*
* 8 pictures of 320*150 in HAM = 288000 bytes. That is why this part has nearly
* the whole memory, and why the loading takes some time.
*----------------------------------------------------------------------------

	include	"hardware.i"

PLAN		equ	$01770		; one plane of it
BILD		equ	$08ca0		; size of one picture, 6 planes * 40 * 150

	org	$35500


Start:
	lea	CUSTOM,a6
	move.l	#$ffffffff,BLTAFWM(a6)
; the logo, 4 planes
	move.l	#Logo,d0
	lea	CopLogo(pc),a0
	move.w	#3,d7
.logo
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addq.w	#8,a0
	addi.l	#$460,d0
	dbf	d7,.logo
	move.l	#Copper,COP1LC(a6)
	bsr.w	Scroller
; fade it in
	moveq	#1,d5
	moveq	#15,d2
.in
	lea	LogoCols(pc),a1
	lea	CopCols(pc),a2
	move.w	#4,d6
	move.w	#16,d7
	bsr.w	Fade
	addq.w	#1,d5
	bsr.w	WaitVBL
	dbf	d2,.in
; 350 frames with only text
	move.w	#$15d,d7
.vanta
	move.w	d7,-(sp)
	bsr.w	Scroller
	bsr.w	WaitVBL
	move.w	(sp)+,d7
	dbf	d7,.vanta
; now drop the picture from above, it bounces
	move.w	#$15d,d7
.ner
	move.w	d7,-(sp)
	bsr.w	NyBild
	bsr.w	Scroller
	bsr.w	WaitVBL
	lea	SinTab15(pc),a0			; y = sin * height
	move.w	StudsVinkel(pc),d0
	add.w	d0,d0
	move.w	0(a0,d0.w),d1
	muls.w	StudsHojd(pc),d1
	add.l	d1,d1
	swap	d1
	move.w	#255,d2				; last line
	sub.w	d1,d2
	move.b	d2,CopSlut			; stop the picture here
	mulu.w	#40,d1				; and don't show the first lines of it
	addq.w	#4,StudsVinkel			; 4 degrees every frame
	cmpi.w	#180,StudsVinkel
	blt.s	.deg
	subi.w	#180,StudsVinkel
.deg
	subq.w	#1,StudsHojd			; a little lower each time
	bge.s	.hojd
	move.w	#0,StudsHojd
.hojd
	move.l	FrakBild(pc),d0
	add.l	d1,d0
	lea	CopFrak(pc),a0
	move.w	#5,d7
.plan
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addq.w	#8,a0
	addi.l	#PLAN,d0
	dbf	d7,.plan
	ori.w	#$6000,CopHam+2			; 6 planes. The first time it is turned on
	move.w	(sp)+,d7
	dbf	d7,.ner
; play it, 4400 frames. The left button is quicker
	move.w	#$112f,d7
.visa
	move.w	d7,-(sp)
	bsr.w	NyBild
	bsr.w	Scroller
	move.l	FrakBild(pc),d0
	lea	CopFrak(pc),a0
	move.w	#5,d7
.plan2
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addq.w	#8,a0
	addi.l	#PLAN,d0
	dbf	d7,.plan2
	bsr.w	WaitVBL
	move.w	(sp)+,d7
	btst.b	#6,CIAAPRA
	beq.s	.bort
	dbf	d7,.visa
.bort
; and up again, the same thing backwards
	move.w	#189,d7
.upp
	move.w	d7,-(sp)
	bsr.w	NyBild
	bsr.w	Scroller
	bsr.w	WaitVBL
	lea	SinTab15(pc),a0
	move.w	StudsVinkel(pc),d0
	add.w	d0,d0
	move.w	0(a0,d0.w),d1
	muls.w	StudsHojd(pc),d1
	add.l	d1,d1
	swap	d1
	move.w	#255,d2
	sub.w	d1,d2
	move.b	d2,CopSlut
	mulu.w	#40,d1
	addq.w	#4,StudsVinkel
	cmpi.w	#180,StudsVinkel
	blt.s	.deg2
	subi.w	#180,StudsVinkel
.deg2
	addq.w	#1,StudsHojd
	bge.s	.hojd2
	move.w	#0,StudsHojd
.hojd2
	move.l	FrakBild(pc),d0
	add.l	d1,d0
	lea	CopFrak(pc),a0
	move.w	#5,d7
.plan3
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addq.w	#8,a0
	addi.l	#PLAN,d0
	dbf	d7,.plan3
	ori.w	#$6000,CopHam+2
	move.w	(sp)+,d7
	dbf	d7,.upp
; fade out the logo
	moveq	#16,d5
	moveq	#15,d2
.out
	lea	LogoCols(pc),a1
	lea	CopCols(pc),a2
	move.w	#4,d6
	move.w	#16,d7
	bsr.w	Fade
	subq.w	#1,d5
	bsr.w	WaitVBL
	dbf	d2,.out
	rts

	include	"part9/vars1.s"

*----------------------------------------------------------------------------
* Next picture in every frame. (50 pictures each second !)
*----------------------------------------------------------------------------
NyBild:
	cmpi.l	#BILD*8,BildNr
	blt.s	.ok
	subi.l	#BILD*8,BildNr
.ok
	lea	Fraktal(pc),a0
	add.l	BildNr(pc),a0
	move.l	a0,FrakBild
	addi.l	#BILD,BildNr
	rts

	include	"part9/vars2.s"

*============================================================================
* The scroller. Exactly the one from part 2, look there. Only the font table is
* before the font here also.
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
	lea	ScrollBuf(pc),a2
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
	lea	ScrollBuf(pc),a2
	lea	2(a2,d0.w),a2			; next word is the left edge
	move.l	a2,d0
	move.w	d0,CopPlan+6
	swap	d0
	move.w	d0,CopPlan+2
	rts

	include	"part9/scroll.s"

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
* One step from the colours in the copperlist towards the new ones. Call it 16
* times and you are there, no matter what was there before.
*
* a1 = new colours   a2 = copperlist   d7 = number of colours
*----------------------------------------------------------------------------
FadaTill:
; (not used here)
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

WaitVBL:
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmp.l	#$13600,d0
	bne.s	WaitVBL
.past
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmp.l	#$13700,d0
	bne.s	.past
	rts

WaitBlit:
	btst.b	#6,DMACONR(a6)
	bne.s	WaitBlit
	rts

	include	"part9/vars.s"

	include	"part9/sintab.s"

	include	"part9/copper.s"
ScrollFont:					; the same font as in part 2
	incbin	"gfx/part2_scrollfont_960x16x1.raw"	; 1920 bytes
ScrollBuf:					; 16 lines * 2 * 46 bytes
	ds.w	736
Logo:						; not interleaved
	incbin	"gfx/part9_logo_320x28x4.raw"	; 4480 bytes
LogoCols:
	dc.w	$0000,$0ebf,$0daf,$0c9f,$0b8f,$0a7e,$096d,$085c
	dc.w	$074b,$063a,$0529,$0418,$0307,$0206,$0105,$0103
Fraktal:					; 8 HAM pictures, not interleaved
	incbin	"gfx/part9_fractal_320x150x6x8.raw"	; 288000 bytes
