*----------------------------------------------------------------------------
* Part1.s - stars, credits and the ENIGMA logo
* Part 1: the phenomenal PHENOMENA association proudly presents...
*
* 120 stars in 3d behind the texts. Three screens of 3 planes: one is shown,
* one gets cleared by the blitter and one is drawn by the processor. The text
* is in plane 4 and lies still.
*
* The stars follow a script (StarScript): move forward, turn, turn back... At the
* end they fly past us one by one and don't come back, and then the logo.
*----------------------------------------------------------------------------

	include	"hardware.i"

	org	$35500


Start:
	lea	CUSTOM,a6
	move.l	#$ffffffff,BLTAFWM(a6)
	bsr.w	BytSkarm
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
; table for y * 44
	lea	YTab,a0
	move.w	#$10f,d7			; 272 rader
	moveq	#0,d0
.ytab
	move.w	d0,d1
	mulu.w	#44,d1
	move.w	d1,(a0)+
	addq.w	#1,d0
	dbf	d7,.ytab
	bsr.w	MakeStars
; plane 4 = the text
	move.l	#TextPlane,d0
	swap	d0
	move.w	d0,CopTextHi+2
	swap	d0
	move.w	d0,CopTextLo+2
; logo, 5 planes
	move.l	#Logo,d0
	lea	CopLogoPl(pc),a0
	move.w	#4,d7
.logo
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addq.w	#8,a0
	addi.l	#$14c8,d0
	dbf	d7,.logo
; clear all three screens
	lea	Screen1,a0
	move.l	#$8c3f,d7
.clear
	clr.l	(a0)+
	dbf	d7,.clear
; tona upp stjärnorna: 16 steps, 4 frames each
	move.l	#Copper1,COP1LC(a6)
	moveq	#0,d5
	moveq	#4,d6
	moveq	#8,d7
	moveq	#15,d4
.fadein
	movem.w	d4-d7,-(sp)
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	movem.w	(sp)+,d4-d7
	lea	StarCols(pc),a1
	lea	CopStar(pc),a2
	bsr.w	Fade
	addq.w	#1,d5
	dbf	d4,.fadein
	move.w	#219,d7				; 220 frames with only stars
.wait
	move.w	d7,-(sp)
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	move.w	(sp)+,d7
	dbf	d7,.wait
; the credits, one after the other
	lea	Text1(pc),a0			; x and y of the middle
	move.w	#176,d0
	move.w	#136,d1
	bsr.w	SkrivText
	lea	Text2(pc),a0
	move.w	#176,d0
	move.w	#136,d1
	bsr.w	SkrivText
	lea	Text3(pc),a0
	move.w	#176,d0
	move.w	#136,d1
	bsr.w	SkrivText
	lea	Text4(pc),a0
	move.w	#176,d0
	move.w	#136,d1
	bsr.w	SkrivText
	lea	Text5(pc),a0
	move.w	#176,d0
	move.w	#136,d1
	bsr.w	SkrivText
	move.w	#109,d7				; let the music go on a bit
.wait2
	move.w	d7,-(sp)
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	move.w	(sp)+,d7
	dbf	d7,.wait2
; the last 30 frames: no new stars any more
	move.w	#29,d7
.wait3
	move.w	d7,-(sp)
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	StjarnorUt
	move.w	(sp)+,d7
	dbf	d7,.wait3
; and now the logo
	move.l	#Copper2,COP1LC(a6)
	move.w	#14,d7
.logoin
	move.w	d7,-(sp)
	bsr.w	WaitVBL
	lea	LogoCols,a1
	lea	CopLogo(pc),a2
	move.w	#32,d7
	moveq	#4,d6
	moveq	#16,d5				; d5 = 16 - counter
	sub.w	(sp),d5
	bsr.w	Fade
	move.w	(sp)+,d7
	dbf	d7,.logoin
	move.w	#$12b,d7			; show it for 6 seconds
.show
	bsr.w	WaitVBL
	dbf	d7,.show
	move.w	#15,d7
.logout
	move.w	d7,-(sp)
	bsr.w	WaitVBL
	lea	LogoCols,a1
	lea	CopLogo(pc),a2
	move.w	#32,d7
	moveq	#4,d6
	move.w	(sp),d5
	bsr.w	Fade
	move.w	(sp)+,d7
	dbf	d7,.logout
	rts

*============================================================================
* Write a text of several lines. The same as in the main program, but now the
* stars must go on all the time.
*
* a0 = text	d0,d1 = middle of it
*============================================================================
SkrivText:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	TextPlane,a0
; clear the old text, 4 lines every frame
	move.w	#67,d7				; 68 times
.clr
	movem.l	d7/a0,-(sp)
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	movem.l	(sp)+,d7/a0
	bsr.w	WaitBlit
	move.l	a0,BLTDPT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#0,BLTDMOD(a6)
	move.w	#$116,BLTSIZE(a6)		; 4 lines x 22 words
	lea	$b0(a0),a0
	dbf	d7,.clr
	movem.l	(sp)+,d0-d7/a0-a6
	lea	(a0),a1				; pass 1: width of the lines
	lea	LineX(pc),a2
	lea	CharTab(pc),a3
	moveq	#0,d2
	moveq	#0,d3
.width
	move.b	(a1)+,d4
	cmp.b	#1,d4
	beq.s	.end
	bgt.s	.letter
	lsr.w	#1,d2				; next line
	neg.w	d2
	add.w	d0,d2
	move.w	d2,(a2)+
	addi.w	#22,d3
	moveq	#0,d2
	bra.s	.width
.letter
	ext.w	d4
	subi.w	#32,d4
	lsl.w	#2,d4
	add.w	2(a3,d4.w),d2
	bra.s	.width
.end
	lsr.w	#1,d2
	neg.w	d2
	add.w	d0,d2
	move.w	d2,(a2)+
	addi.w	#18,d3
	lsr.w	#1,d3
	sub.w	d3,d1
	lea	LineX(pc),a1
	move.w	(a1)+,d0
.draw
	movem.l	d0-d1/a0-a1,-(sp)		; one frame for each letter
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	movem.l	(sp)+,d0-d1/a0-a1
	move.b	(a0)+,d2
	cmp.b	#1,d2
	beq.w	.skip
	bgt.s	.char
	move.w	(a1)+,d0			; ny rad
	addi.w	#22,d1
	bra.s	.draw
.char
	lea	CharTab(pc),a2
	lea	Font,a3
	ext.w	d2
	subi.w	#32,d2
	lsl.w	#2,d2
	move.w	2(a2,d2.w),d6
	move.w	0(a2,d2.w),d2
	lea	0(a3,d2.w),a3
	lea	CharBuf(pc),a4			; copy to a buffer, 18 lines
	move.w	#17,d7
.copy
	move.l	(a3),(a4)+
	clr.w	(a4)+
	lea	$28(a3),a3
	dbf	d7,.copy
	lea	TextPlane,a3
	lea	CharBuf(pc),a4
	move.w	d0,d2
	move.w	d1,d3
	move.b	d2,d4
	mulu.w	#44,d3
	lsr.w	#4,d2
	add.w	d2,d2
	add.w	d2,d3
	lea	0(a3,d3.w),a3
	andi.w	#$f,d4
	ror.w	#4,d4
	move.w	d4,d5
	ori.w	#$fca,d5
	bsr.w	WaitBlit
	move.l	#$260000,BLTCMOD(a6)
	move.l	#$26,BLTAMOD(a6)
	move.l	a3,BLTCPT(a6)
	move.l	a4,BLTBPT(a6)
	move.l	a4,BLTAPT(a6)
	move.l	a3,BLTDPT(a6)
	move.w	d5,BLTCON0(a6)
	move.w	d4,BLTCON1(a6)
	move.w	#$483,BLTSIZE(a6)		; 18 lines, 3 words
	add.w	d6,d0
	bra.w	.draw
; fade the text up...
.skip
	move.w	#15,d7
.up
	move.w	d7,-(sp)
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	lea	TextCols(pc),a1
	lea	CopText(pc),a2
	move.w	#8,d7
	bsr.w	FadaTill
	move.w	(sp)+,d7
	dbf	d7,.up
; ...let them read it...
	move.w	#199,d7
.read
	move.w	d7,-(sp)
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	move.w	(sp)+,d7
	dbf	d7,.read
; ...and fade it out
	move.w	#15,d7
.down
	move.w	d7,-(sp)
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	bsr.w	BytSkarm
	bsr.w	RensaSkarm
	bsr.w	Stjarnor
	lea	StarCols(pc),a1
	lea	CopText(pc),a2
	move.w	#8,d7
	bsr.w	FadaTill
	move.w	(sp)+,d7
	dbf	d7,.down
	rts

	include	"part1/tables.s"

*----------------------------------------------------------------------------
* Make 120 stars with random coordinates -128 to 127 (in the high byte).
*----------------------------------------------------------------------------
MakeStars:
	move.l	#$24334321,d0			; seed
	bsr.w	RndInit
	lea	Stars,a0
	move.w	#119,d7
.loop
	move.w	#$100,d0
	bsr.w	Rnd
	subi.w	#128,d0
	lsl.w	#8,d0
	move.w	d0,(a0)+
	move.w	#$100,d0
	bsr.w	Rnd
	subi.w	#128,d0
	lsl.w	#8,d0
	move.w	d0,(a0)+
	move.w	#$100,d0
	bsr.w	Rnd
	subi.w	#128,d0
	lsl.w	#8,d0
	move.w	d0,(a0)+
	dbf	d7,.loop
	rts

RensaSkarm:
	bsr.w	WaitBlit
	move.l	Rensas(pc),BLTDPT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#0,BLTDMOD(a6)
	move.w	#$cc16,BLTSIZE(a6)		; 3 planes * 272 lines, 22 words
	rts

*============================================================================
* The stars. Turn, move and draw them.
*
* The whole matrix sits as displacements inside the loop, and every
* multiplication is a "move.b d8(a3,dx.w)" in the table. No muls at all for the
* rotation, only 2 for the perspective.
*============================================================================
Stjarnor:
	subq.w	#1,StarTime			; time for the next move in the script ?
	bgt.s	.same
	move.l	ScriptPtr(pc),a0		; ja
	move.w	(a0)+,StarTime
	movem.w	(a0)+,d0-d5
	movem.w	d0-d2,StarSpeed
	movem.w	d3-d5,StarSpin
	move.l	a0,ScriptPtr
.same
	movem.w	StarVinkel(pc),d0-d2
	movem.w	StarSpin(pc),d3-d5
	add.w	d3,d0
	add.w	d4,d1
	add.w	d5,d2
	bsr.w	Vinklar				; 0-359
	movem.w	d0-d2,StarVinkel
	lea	MulMid,a3			; middle of the table
	lea	SinTab(pc),a4
	lea	$b4(a4),a5
	add.w	d0,d0				; words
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
	move.b	1(a5),StarXX
	move.b	3(a5),StarYX
	move.b	5(a5),StarZX
	move.b	7(a5),StarXY
	move.b	9(a5),StarYY
	move.b	$b(a5),StarZY
	move.b	$d(a5),StarXZ
	move.b	$f(a5),StarYZ
	move.b	$11(a5),StarZZ
; and the speed too
	movem.w	StarSpeed(pc),d0-d2
	lsl.w	#8,d0
	lsl.w	#8,d1
	lsl.w	#8,d2
	move.w	d0,StarDX
	move.w	d1,StarDY
	move.w	d2,StarDZ
	move.w	#176,a4				; middle of the screen
	move.w	#136,a5
	move.w	#200,d6				; distance to the eye
	lea	Stars,a1
	move.l	Ritas(pc),a2
	lea	YTab,a6
	move.w	#119,d7
.star
	movem.w	(a1),d0-d2			; x, y, z
StarDX	equ	*+2				; speed
	addi.w	#9,(a1)+			; +9 is overwritten with the speed
StarDY	equ	*+2				; patched by the program
	addi.w	#9,(a1)+
StarDZ	equ	*+2				; patched by the program
	addi.w	#9,(a1)+
StarXX	equ	*+3				; matrix
	move.b	0(a3,d0.w),d3			; new x = x*m0 + y*m1 + z*m2
	ext.w	d3
StarYX	equ	*+3				; patched by the program
	move.b	0(a3,d1.w),d4
	ext.w	d4
	add.w	d4,d3
StarZX	equ	*+3				; patched by the program
	move.b	0(a3,d2.w),d4
	ext.w	d4
	add.w	d4,d3
StarXY	equ	*+3				; patched by the program
	move.b	0(a3,d0.w),d4			; new y
StarYY	equ	*+3				; patched by the program
	move.b	0(a3,d1.w),d5
	ext.w	d4
	ext.w	d5
	add.w	d5,d4
StarZY	equ	*+3				; patched by the program
	move.b	0(a3,d2.w),d5
	ext.w	d5
	add.w	d5,d4
StarXZ	equ	*+3				; patched by the program
	move.b	0(a3,d0.w),d0			; new z
StarYZ	equ	*+3				; patched by the program
	move.b	0(a3,d1.w),d1
StarZZ	equ	*+3				; patched by the program
	move.b	0(a3,d2.w),d5
	ext.w	d0
	ext.w	d1
	ext.w	d5
	add.w	d0,d1
	add.w	d1,d5
	add.w	d6,d5				; + distance
	beq.s	.noper				; don't divide by zero, that's not healthy
	muls.w	d6,d3				; perspective
	muls.w	d6,d4
	divs.w	d5,d3
	divs.w	d5,d4
.noper
	add.w	a4,d3
	blt.s	.next				; outside of the screen ?
	add.w	a5,d4
	blt.s	.next
	cmp.w	#$160,d3
	bge.s	.next
	cmp.w	#$110,d4
	bge.s	.next
	add.w	d4,d4
	move.w	0(a6,d4.w),d4			; y*44
	move.b	d3,d0
	lsr.w	#3,d3
	add.w	d3,d4
	not.b	d0				; bit number
; the depth gives the colour, one bit for each plane
	subi.w	#64,d5
	cmp.w	#255,d5
	bgt.s	.next				; too far away
	lea	0(a2,d4.w),a0
	btst.l	#5,d5
	bne.s	.p2
	bset.b	d0,(a0)
.p2
	btst.l	#6,d5
	bne.s	.p3
	bset.b	d0,$2ec0(a0)
.p3
	btst.l	#7,d5
	bne.s	.next
	bset.b	d0,$5d80(a0)
.next
	dbf	d7,.star
	lea	CUSTOM,a6
	rts

*----------------------------------------------------------------------------
* The same thing once more, but stars that have passed the eye are dead and stay
* dead. (yes, i copied the whole routine)
*----------------------------------------------------------------------------
StjarnorUt:
	subq.w	#1,StarTime
	bgt.s	.same
	move.l	ScriptPtr(pc),a0
	move.w	(a0)+,StarTime
	movem.w	(a0)+,d0-d5
	movem.w	d0-d2,StarSpeed
	movem.w	d3-d5,StarSpin
	move.l	a0,ScriptPtr
.same
	movem.w	StarVinkel(pc),d0-d2
	movem.w	StarSpin(pc),d3-d5
	add.w	d3,d0
	add.w	d4,d1
	add.w	d5,d2
	bsr.w	Vinklar
	movem.w	d0-d2,StarVinkel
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
	move.b	1(a5),UtXX
	move.b	3(a5),UtYX
	move.b	5(a5),UtZX
	move.b	7(a5),UtXY
	move.b	9(a5),UtYY
	move.b	$b(a5),UtZY
	move.b	$d(a5),UtXZ
	move.b	$f(a5),UtYZ
	move.b	$11(a5),UtZZ
	movem.w	StarSpeed(pc),d0-d2
	lsl.w	#8,d0
	lsl.w	#8,d1
	lsl.w	#8,d2
	move.w	d0,UtDX
	move.w	d1,UtDY
	move.w	d2,UtDZ
	lea	StarDead(pc),a4			; dead or alive
	move.w	#136,a5
	move.w	#200,d6
	lea	Stars,a1
	move.l	Ritas(pc),a2
	lea	YTab,a6
	move.w	#119,d7
.star
	tst.b	(a4)+
	beq.s	.alive
	addq.w	#6,a1				; dead, take the next
	bra.w	.next
.alive
	movem.w	(a1),d0-d2
UtDX	equ	*+2				; speed
	addi.w	#9,(a1)+
UtDY	equ	*+2				; patched by the program
	addi.w	#9,(a1)+
UtDZ	equ	*+2				; patched by the program
	addi.w	#9,(a1)+
UtXX	equ	*+3				; matrix
	move.b	0(a3,d0.w),d3
	ext.w	d3
UtYX	equ	*+3				; patched by the program
	move.b	0(a3,d1.w),d4
	ext.w	d4
	add.w	d4,d3
UtZX	equ	*+3				; patched by the program
	move.b	0(a3,d2.w),d4
	ext.w	d4
	add.w	d4,d3
UtXY	equ	*+3				; patched by the program
	move.b	0(a3,d0.w),d4
UtYY	equ	*+3				; patched by the program
	move.b	0(a3,d1.w),d5
	ext.w	d4
	ext.w	d5
	add.w	d5,d4
UtZY	equ	*+3				; patched by the program
	move.b	0(a3,d2.w),d5
	ext.w	d5
	add.w	d5,d4
UtXZ	equ	*+3				; patched by the program
	move.b	0(a3,d0.w),d0
UtYZ	equ	*+3				; patched by the program
	move.b	0(a3,d1.w),d1
UtZZ	equ	*+3				; patched by the program
	move.b	0(a3,d2.w),d5
	ext.w	d0
	ext.w	d1
	ext.w	d5
	add.w	d0,d1
	add.w	d1,d5
	cmp.w	#-113,d5			; behind us ?
	bgt.s	.front
	st	-1(a4)				; dö!
.front
	add.w	d6,d5
	beq.s	.noper
	muls.w	d6,d3
	muls.w	d6,d4
	divs.w	d5,d3
	divs.w	d5,d4
.noper
	addi.w	#176,d3
	blt.s	.next
	add.w	a5,d4
	blt.s	.next
	cmp.w	#$160,d3
	bge.s	.next
	cmp.w	#$110,d4
	bge.s	.next
	add.w	d4,d4
	move.w	0(a6,d4.w),d4
	move.b	d3,d0
	lsr.w	#3,d3
	add.w	d3,d4
	not.b	d0
	subi.w	#64,d5
	cmp.w	#255,d5
	bgt.s	.next
	lea	0(a2,d4.w),a0
	btst.l	#5,d5
	bne.s	.p2
	bset.b	d0,(a0)
.p2
	btst.l	#6,d5
	bne.s	.p3
	bset.b	d0,$2ec0(a0)
.p3
	btst.l	#7,d5
	bne.s	.next
	bset.b	d0,$5d80(a0)
.next
	dbf	d7,.star
	lea	CUSTOM,a6
	rts

	include	"part1/stars.s"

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
* Wait for the vbl and turn the three screens around: the one we have drawn is
* shown, the clean one gets drawn, and the old one will be cleared.
*----------------------------------------------------------------------------
BytSkarm:
	bsr.w	WaitVBL
	move.l	Ritas(pc),d0
	move.l	Rensas(pc),Ritas
	move.l	Visas(pc),Rensas
	move.l	d0,Visas
	lea	CopPlanes(pc),a0		; 3 planes in the copperlist
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addi.l	#$2ec0,d0
	swap	d0
	move.w	d0,$a(a0)
	swap	d0
	move.w	d0,$e(a0)
	addi.l	#$2ec0,d0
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

	include	"part1/rndseed.s"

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

	include	"part1/vars.s"

	include	"part1/texts.s"

	include	"part1/sintab.s"

	include	"part1/copper.s"

	include	"part1/data.s"

	include	"part1/buffers.s"
