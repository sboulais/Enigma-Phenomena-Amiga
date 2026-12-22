*----------------------------------------------------------------------------
* Part10.s - last messages
* Part 10: the messages. (the last part)
*
* The first screen in the demo in hires: 672 pixels wide with 4 planes, and 270 stars.
*
* The stars are sprites. A sprite can be used again as soon as it is finished, so
* sprite 0, 2 and 4 have 90 small sprites of one line each, below each other. To move
* all stars only one byte for each has to be changed, and that is
* done in the vbl while the main program draws the text.
*----------------------------------------------------------------------------

	include	"hardware.i"

	org	$35500


Start:
	lea	CUSTOM,a6
	move.l	#$ffffffff,BLTAFWM(a6)
	bsr.w	InitStars			; the stars
	move.l	VEC_LEVEL3.w,OldVBL		; put the old vbl in our jmp
; bitplanes in the copperlist
	lea	CopPlanes+2(pc),a1
	move.l	#Screen,d0
	move.w	#3,d7
.plan
	swap	d0
	move.w	d0,(a1)
	swap	d0
	move.w	d0,4(a1)
	addq.w	#8,a1
	addi.l	#84,d0
	dbf	d7,.plan
; clear the screen
	lea	Screen(pc),a1
	move.w	#$3870,d7
.clear
	clr.l	(a1)+
	subq.l	#1,d7
	bgt.s	.clear
	move.l	#StarVBL,VEC_LEVEL3.w		; now the stars start to move
	move.l	#Copper,COP1LC(a6)
	move.w	#$83e0,DMACON(a6)		; sprites on
; fade in the two bars
	move.w	#15,d4
	moveq	#1,d5
.in
	lea	BarCols1(pc),a1
	lea	CopBar1(pc),a2
	moveq	#8,d6
	moveq	#9,d7
	bsr.w	Fade
	lea	BarCols2(pc),a1
	lea	CopBar2(pc),a2
	bsr.w	Fade
	addq.w	#1,d5
	moveq	#1,d0
	bsr.w	WaitFrames
	dbf	d4,.in
; and then the stars
	move.w	#15,d4
	moveq	#1,d5
.in2
	lea	StarCols(pc),a1
	lea	CopStars(pc),a2
	moveq	#12,d6
	moveq	#3,d7
	bsr.w	Fade
	addq.w	#1,d5
	moveq	#6,d0
	bsr.w	WaitFrames
	dbf	d4,.in2
	move.w	#50,d0				; one second
	bsr.w	WaitFrames
; the messages: text, x, y, and how long
	lea	Text1(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text2(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text3(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text4(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text5(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text6(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text7(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text8(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text9(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text10(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text11(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text12(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text13(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#250,d2
	bsr.w	Sida
	lea	Text14(pc),a0
	move.w	#$15a,d0
	move.w	#86,d1
	move.w	#1000,d2
	bsr.w	Sida
; fade out the stars...
	move.w	#50,d0
	bsr.w	WaitFrames
	move.w	#15,d4
	moveq	#16,d5
.out
	lea	StarCols(pc),a1
	lea	CopStars(pc),a2
	moveq	#12,d6
	moveq	#3,d7
	bsr.w	Fade
	subq.w	#1,d5
	moveq	#6,d0
	bsr.w	WaitFrames
	dbf	d4,.out
; ...and the bars
	move.w	#15,d4
	moveq	#16,d5
.out2
	lea	BarCols1(pc),a1
	lea	CopBar1(pc),a2
	moveq	#8,d6
	moveq	#9,d7
	bsr.w	Fade
	lea	BarCols2(pc),a1
	lea	CopBar2(pc),a2
	bsr.w	Fade
	subq.w	#1,d5
	moveq	#1,d0
	bsr.w	WaitFrames
	dbf	d4,.out2
; all sprites off
	lea	CUSTOM,a6
	moveq	#1,d0
	bsr.w	WaitFrames
	move.w	#$20,DMACON(a6)			; disable SPRITE
	lea	SPR0PT(a6),a5
	moveq	#7,d7
.noll
	move.l	#0,(a5)+
	dbf	d7,.noll
	move.l	OldVBL(pc),VEC_LEVEL3.w
	rts

	include	"part10/colours.s"

*----------------------------------------------------------------------------
* The new vbl: first the stars, then on to the old one with the music. The address in the
* jmp is written by the program.
*----------------------------------------------------------------------------
StarVBL:
	bsr.w	FlyttaStars
OldVBL	equ	*+2				; the old vector
	jmp	$0

*============================================================================
* Show one page.	a0 = text	d0,d1 = middle of the screen	d2 = frames
*
* In the text: 0 = next line, 1 = end
*============================================================================
Sida:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	d2,Tid
	bsr.w	WaitBlit
	move.l	#Screen,BLTDPT(a6)		; clear
	move.w	#0,BLTDMOD(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#$ac2a,BLTSIZE(a6)		; 172 lines * 4 planes
; first time: how long is every line ? It should be centered
	lea	(a0),a1
	lea	RadX(pc),a2			; here we put x for each line
	lea	FontTab(pc),a3
	moveq	#0,d2
	moveq	#0,d3
.mat
	move.b	(a1)+,d4
	cmp.b	#1,d4
	beq.s	.slut
	bgt.s	.bokstav
	lsr.w	#1,d2
	neg.w	d2
	add.w	d0,d2
	move.w	d2,(a2)+
	addi.w	#20,d3				; 20 lines each
	moveq	#0,d2
	bra.s	.mat
.bokstav
	ext.w	d4
	subi.w	#32,d4
	lsl.w	#2,d4
	add.w	2(a3,d4.w),d2
	addq.w	#2,d2				; 2 pixels between the letters
	bra.s	.mat
.slut
	lsr.w	#1,d2
	neg.w	d2
	add.w	d0,d2
	move.w	d2,(a2)+
	addi.w	#20,d3
	lsr.w	#1,d3				; and centered up and down too
	sub.w	d3,d1
; second time: write it
	lea	RadX(pc),a1
	lea	FontTab(pc),a3
	move.w	(a1)+,d0
.skriv
	move.b	(a0)+,d2
	cmp.b	#1,d2
	beq.w	.in
	bgt.s	.rita
	move.w	(a1)+,d0
	addi.w	#20,d1
	bra.s	.skriv
.rita
	bsr.w	Bokstav
	ext.w	d2
	subi.w	#32,d2
	lsl.w	#2,d2
	add.w	2(a3,d2.w),d0
	addq.w	#2,d0
	bra.s	.skriv
.in
; fade it in. In the beginning the stars are in front of the letters, and when the text
; is half bright they go behind it ! (bplcon2)
	moveq	#1,d5
	move.w	#15,d2
.fadein
	lea	FontCols(pc),a1
	lea	CopFont(pc),a2
	moveq	#4,d6
	moveq	#16,d7
	bsr.w	Fade
	moveq	#2,d0
	bsr.w	WaitFrames
	addq.w	#1,d5
	cmp.w	#9,d5
	blt.s	.inte
	clr.w	CopPri+2
.inte
	dbf	d2,.fadein
	move.w	Tid,d0				; read it !
	bsr.w	WaitFrames
; and out again
	move.w	#0,CopPri+2
	moveq	#16,d5
	move.w	#15,d2
.fadeut
	lea	FontCols(pc),a1
	lea	CopFont(pc),a2
	moveq	#4,d6
	moveq	#16,d7
	bsr.w	Fade
	moveq	#2,d0
	bsr.w	WaitFrames
	subq.w	#1,d5
	cmp.w	#9,d5
	bgt.s	.inte2
	move.w	#36,CopPri+2
.inte2
	dbf	d2,.fadeut
	movem.l	(sp)+,d0-d7/a0-a6
	rts

	include	"part10/vars1.s"

*============================================================================
* Write one letter.	d0,d1 = x,y	d2 = letter
*
* The letter goes through a small buffer with one more word on the right side, that
* we need for the shift. Then a blit with the letter as its own mask, in all planes.
*============================================================================
Bokstav:
	movem.l	d0-d7/a0-a6,-(sp)
	ext.w	d2
	subi.w	#32,d2
	lsl.w	#2,d2
	lea	FontTab(pc),a1
	lea	Font(pc),a2
	add.w	0(a1,d2.w),a2
	lea	BokBuf(pc),a3
	move.w	#75,d7				; 19 lines * 4 planes
.kopia
	move.l	(a2),(a3)+
	move.w	4(a2),(a3)+
	add.w	#80,a2
	addq.w	#2,a3
	dbf	d7,.kopia
	lea	Screen(pc),a3
	lea	BokBuf(pc),a4
	move.w	d0,d2
	move.w	d1,d3
	move.b	d2,d4
	mulu.w	#$150,d3			; 4 planes * 84
	lsr.w	#4,d2
	add.w	d2,d2
	add.w	d2,a3
	lea	0(a3,d3.l),a3
	andi.w	#$f,d4
	ror.w	#4,d4
	move.w	d4,d5
	ori.w	#$fca,d5
	bsr.w	WaitBlit
	move.l	#$4c0000,BLTCMOD(a6)
	move.l	#$4c,BLTAMOD(a6)
	move.l	a3,BLTCPT(a6)
	move.l	a4,BLTBPT(a6)
	move.l	a4,BLTAPT(a6)
	move.l	a3,BLTDPT(a6)
	move.w	d5,BLTCON0(a6)
	move.w	d4,BLTCON1(a6)
	move.w	#$1304,BLTSIZE(a6)		; 76 lines, 4 words
	movem.l	(sp)+,d0-d7/a0-a6
	rts

	include	"part10/fonttab.s"

*----------------------------------------------------------------------------
* Move the stars: 1, 2 and 3 steps (every step is 2 lores pixels). It goes around by itself,
* a byte is never bigger than 255.
*----------------------------------------------------------------------------
FlyttaStars:
	movem.l	d7/a2,-(sp)
	lea	Stars1+1(pc),a2
	move.w	#89,d7
.loop
	addq.b	#1,(a2)
	addq.b	#2,$2d4(a2)
	addq.b	#3,$5a8(a2)
	addq.w	#8,a2
	dbf	d7,.loop
	movem.l	(sp)+,d7/a2
	rts

*============================================================================
* Make 3 * 90 stars at random places. The nearest ones are the brightest.
*============================================================================
InitStars:
	move.l	#$12343234,d0
	bsr.w	RndInit
	lea	Stars1(pc),a0
	lea	Stars2(pc),a1
	lea	Stars3(pc),a2
	move.w	#89,d6				; first line
	move.w	#89,d7
.star
	move.w	d6,d1
	move.l	#$40004,d5			; colour 3
	lea	(a0),a5
	bsr.s	Stjarna
	lea	(a5),a0
	move.w	d6,d1
	addq.w	#1,d1
	moveq	#4,d5				; colour 1
	lea	(a1),a5
	bsr.s	Stjarna
	lea	(a5),a1
	move.w	d6,d1
	addq.w	#2,d1
	move.l	#$40000,d5			; colour 2
	lea	(a2),a5
	bsr.s	Stjarna
	lea	(a5),a2
	addq.w	#2,d6				; two lines down
	dbf	d7,.star
; end of the sprites
	clr.l	(a0)
	clr.l	(a1)
	clr.l	(a2)
; pointers in the copperlist
	lea	SprTab(pc),a0
	lea	CopSprites(pc),a1
	move.w	#7,d7
.spr
	move.l	(a0)+,d0
	move.w	d0,6(a1)
	swap	d0
	move.w	d0,2(a1)
	addq.l	#8,a1
	dbf	d7,.spr
	rts

*----------------------------------------------------------------------------
* One star = one sprite with one line.	a5 = where	d1 = line	d5 = data
*----------------------------------------------------------------------------
Stjarna:
	moveq	#0,d0
	moveq	#0,d2
	move.w	d1,d3
	btst.l	#8,d1				; line > 255 ?
	beq.s	.v1
	ori.b	#4,d2
.v1
	addq.w	#1,d1				; stops on the next line
	btst.l	#8,d1
	beq.s	.v2
	ori.b	#2,d2
.v2
	move.w	#470,d0				; x = 0-469
	bsr.w	Rnd
	asr.w	#1,d0				; x/2...
	bcc.s	.h
	ori.b	#1,d2				; ...and the last bit is in the control word
.h
	move.b	d3,(a5)+
	move.b	d0,(a5)+
	move.b	d1,(a5)+
	move.b	d2,(a5)+
	move.l	d5,(a5)+
	rts

	include	"part10/sprtab.s"

*----------------------------------------------------------------------------
* wait d0 frames
*----------------------------------------------------------------------------
WaitFrames:
	move.l	d1,-(sp)
.wait
	move.l	CUSTOM+VPOSR,d1
	andi.l	#$1ff00,d1
	cmp.l	#$10100,d1
	bne.s	.wait
.past
	move.l	CUSTOM+VPOSR,d1
	andi.l	#$1ff00,d1
	cmp.l	#$10200,d1
	bne.s	.past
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

WaitBlit:
	btst.b	#6,DMACONR(a6)
	bne.s	WaitBlit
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

	include	"part10/rndseed.s"

	include	"part10/texts.s"

	include	"part10/copper.s"

	include	"part10/sprites.s"
Font:						; interleaved
	incbin	"gfx/part10_font_640x80x4.raw"	; 25600 bytes

	include	"part10/buffers.s"
