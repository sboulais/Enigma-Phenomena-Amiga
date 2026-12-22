*----------------------------------------------------------------------------
* Part8.s - Star Wars scroller
* Part 8: the Star Wars scroller.
*
* Real vector letters in perspective, 60 on the screen at the same time, one bitplane.
* And not a single mulu or divu for the points when it runs:
*
*   DjupTab	the text lies on a plane that leans 30 degrees away from us. For every
* 	position along this plane: the line on the screen, and how far away it is
*   XTab	x*200/z for 80 different x and 300 different z
*
* All coordinates in the font are changed into offsets for these two tables at the
* start. Scrolling = add 4 to the pointer in DjupTab.
*----------------------------------------------------------------------------

	include	"hardware.i"

	org	$35500


Start:
	lea	CUSTOM,a6
	move.l	#$ffffffff,BLTAFWM(a6)
	bsr.w	BytSkarm
; the logo, 4 planes after each other
	lea	Logo,a1
	move.l	a1,d0
	lea	CopLogo(pc),a0
	move.w	#3,d7
.logo
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addq.w	#8,a0
	addi.l	#$d70,d0
	dbf	d7,.logo
	bsr.w	Init
; both screens
	lea	Screen1,a1
	move.l	#9600,d7
.clear
	clr.l	(a1)+
	subq.l	#1,d7
	bgt.s	.clear
	move.l	#Copper,COP1LC(a6)
; fade in the logo
	move.w	#15,d2
	moveq	#1,d5
.in
	lea	LogoCols,a1
	lea	CopCols(pc),a2
	moveq	#4,d6
	moveq	#16,d7
	bsr.w	Fade
	bsr.w	WaitVBL
	addq.w	#1,d5
	dbf	d2,.in
; 2050 frames
	move.w	#$801,d7
.main
	move.w	d7,-(sp)
	bsr.w	RensaSkarm			; the blitter clears while we calculate the lines...
	bsr.w	RitaText
	bsr.w	WaitBlit			; ...and fills when they are drawn
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.main
; fade out
	move.w	#15,d2
	moveq	#16,d5
.out
	lea	LogoCols,a1
	lea	CopCols(pc),a2
	moveq	#4,d6
	moveq	#16,d7
	bsr.w	Fade
	bsr.w	WaitVBL
	subq.w	#1,d5
	dbf	d2,.out
	rts

RensaSkarm:
	move.l	Ritas(pc),a0
	add.w	#10,a0				; the screen is 64 bytes wide, only the middle is used
	bsr.w	WaitBlit
	move.l	a0,BLTDPT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#$c,BLTDMOD(a6)
	move.w	#$2d1a,BLTSIZE(a6)		; 180 lines, 26 words
	rts

*============================================================================
* Make all the tables, takes a second or so.
*============================================================================
Init:
	lea	SinTab15(pc),a0
	lea	$b4(a0),a1
	move.w	#660,d0				; 330 degrees
	move.w	0(a1,d0.w),d5
	move.w	0(a0,d0.w),d6
; DjupTab: y on the screen, z * 2
	lea	DjupTab(pc),a1
	moveq	#65,d3
	move.w	d3,d4
	move.w	#$207,d7			; 520 positions
.djup
	move.w	d5,d0
	move.w	d6,d1
	muls.w	d3,d0
	muls.w	d4,d1
	sub.l	d1,d0
	add.l	d0,d0
	swap	d0
	move.w	d0,d2
	move.w	d5,d0
	move.w	d6,d1
	muls.w	d3,d1
	muls.w	d4,d0
	add.l	d1,d0				; rotated y
	add.l	d0,d0
	swap	d0
	addi.w	#200,d0				; rotated z
	muls.w	#200,d2				; perspective, 200
	divs.w	d0,d2
	addi.w	#190,d2
	move.w	d2,(a1)+
	subi.w	#200,d0
	add.w	d0,d0
	move.w	d0,(a1)+			; index in XTab
	subq.w	#1,d3
	dbf	d7,.djup
; change the font. All letters end up at the same address several times in
; BokstavTab (the empty one !), but the number of points gets negative and says that
; it is ready
	lea	BokstavTab(pc),a1
.bokstav
	move.l	(a1)+,a2
	move.w	(a2),d7
	subq.w	#1,(a2)
	move.w	d7,d0
	mulu.w	#6,d0				; 6 bytes for a point
	addq.w	#6,d0
	move.w	d0,4(a2)			; here are the lines
	lea	0(a2,d0.w),a3
	subq.w	#1,2(a2)
	move.w	2(a2),a4
	blt.s	.klar
	subq.w	#1,d7
	blt.s	.klar
	lea	6(a2),a2
.punkt
	movem.w	(a2)+,d2-d4
	move.w	d5,d0
	move.w	d6,d1
	muls.w	d3,d0
	muls.w	d4,d1
	sub.l	d1,d0
	add.l	d0,d0
	swap	d0
	lsl.w	#2,d0				; -y * 4 = offset in DjupTab
	neg.w	d0
	move.w	d0,-4(a2)
	move.w	d5,d0
	move.w	d6,d1
	muls.w	d3,d1
	muls.w	d4,d0
	add.l	d1,d0
	add.l	d0,d0
	swap	d0
	add.w	d0,d0				; z * 2
	move.w	d0,-2(a2)
	divs.w	#5,d2				; x / 5 = line in XTab
	muls.w	#600,d2
	add.w	-2(a2),d2
	move.w	d2,-6(a2)
	dbf	d7,.punkt
	move.w	a4,d2
.linje
	movem.w	(a3)+,d0-d1
	mulu.w	#6,d0				; points * 6
	mulu.w	#6,d1
	movem.w	d0-d1,-4(a3)
	dbf	d2,.linje
.klar
	tst.w	(a1)				; the end ?
	bge.w	.bokstav
; 15 waits, so the text gets darker far away
	lea	DjupTab+908(pc),a1
	lea	CopText(pc),a2
	move.w	#14,d7
.cop
	move.w	(a1),d0
	addi.w	#50,d0
	move.b	d0,(a2)
	sub.w	#32,a1				; 8 positions between them
	addq.w	#8,a2
	dbf	d7,.cop
; characters -> addresses of the letters
	lea	StarText(pc),a1
	lea	TextTab(pc),a2
	lea	BokstavTab(pc),a3
	move.w	#$58d,d7
.text
	move.b	(a1)+,d0
	bne.s	.char
	clr.l	(a2)+				; end mark
	bra.s	.next
.char
	ext.w	d0
	subi.w	#32,d0
	lsl.w	#2,d0
	move.l	0(a3,d0.w),(a2)+
.next
	dbf	d7,.text
; XTab: x from -200 to 195, z from 50 to 349
	lea	XTab,a1
	move.w	#-200,d0
	move.w	#79,d7
.x
	move.w	#50,d2
	move.w	#$12b,d6
.z
	move.w	d0,d1
	muls.w	#200,d1
	divs.w	d2,d1
	addi.w	#$100,d1			; middle of the screen
	move.w	d1,(a1)+
	addq.w	#1,d2
	dbf	d6,.z
	addq.w	#5,d0
	dbf	d7,.x
	rts

*============================================================================
* Draw the text. First only calculate all lines, the blitter is still busy with the
* clearing.
*============================================================================
RitaText:
	move.l	TextPek(pc),a2
	lea	Linjer(pc),a3
	lea	DjupTab+1688(pc),a4		; the closest line of text
	add.w	Lage(pc),a4
	move.w	#5,d5				; 6 lines of text
.rad
	lea	XTab+24000,a1			; x = 0
; centre: count the spaces on the left...
	lea	(a2),a0
	moveq	#0,d0
.left
	move.l	(a0)+,a5
	tst.w	2(a5)
	bge.s	.left2
	addq.w	#7,d0				; half a letter + space
	bra.s	.left
.left2
	lea	$28(a2),a0
; ...and on the right side
	moveq	#0,d1
.right
	move.l	-(a0),a5
	tst.w	2(a5)
	bge.s	.right2
	addq.w	#7,d1
	bra.s	.right
.right2
	sub.w	d0,d1
	asr.w	#1,d1
	mulu.w	#600,d1				; * 600 = one x
	add.w	d1,a1
	add.w	#$b500,a1			; 32 to the left (signed: -19200)
	add.w	2(a4),a1			; and the distance of this line
	moveq	#9,d6				; 10 letters
.bokstav
	move.l	(a2)+,a5
	move.w	2(a5),d7
	blt.s	.blank				; space
	lea	6(a5),a0
	add.w	4(a5),a5
.linje
	movem.w	(a5)+,d0-d1			; from, to
	movem.w	0(a0,d0.w),d2-d3
	move.w	0(a1,d2.w),(a3)+		; x !
	move.w	0(a4,d3.w),(a3)+		; y !
	movem.w	0(a0,d1.w),d2-d3
	move.w	0(a1,d2.w),(a3)+
	move.w	0(a4,d3.w),(a3)+
	dbf	d7,.linje
.blank
	add.w	#4200,a1			; 7 steps to the next letter
	dbf	d6,.bokstav
	sub.w	#260,a4				; and 65 positions to the next line of text
	dbf	d5,.rad
	move.w	#-1,(a3)			; end mark
; draw them
	bsr.w	WaitBlit
	move.w	#$40,BLTCMOD(a6)
	move.w	#$40,BLTDMOD(a6)
	move.w	#$8000,BLTADAT(a6)
	lea	Linjer(pc),a1
	move.l	Ritas(pc),a2
	lea	Octant(pc),a5
	move.w	(a1)+,d0
	blt.w	.slut				; empty screen, nothing to fill
.rita
	movem.w	(a1)+,d1-d3
	cmp.w	d1,d3
	bgt.s	.ner
	exg	d0,d2
	exg	d1,d3
.ner
	moveq	#0,d4
	sub.w	d1,d3
	subq.w	#1,d3
	blt.s	.nasta				; horizontal: not needed
	roxl.b	#1,d4
	sub.w	d0,d2
	bge.s	.o1
	neg.w	d2
.o1
	roxl.b	#1,d4
	move.w	d3,d6
	sub.w	d2,d6
	bge.s	.o2
	exg	d2,d3
.o2
	roxl.b	#1,d4
	move.b	0(a5,d4.w),d4
	add.w	d2,d2
	lsl.w	#6,d1				; 64 bytes, nice and fast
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
	bge.s	.o3
	ori.b	#$40,d4
.o3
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
.nasta
	move.w	(a1)+,d0
	bge.s	.rita
; one fill for all of it
	move.l	Ritas(pc),a1
	add.w	#$2cfc,a1			; last word of line 179
	bsr.w	WaitBlit
	move.l	a1,BLTAPT(a6)
	move.l	a1,BLTDPT(a6)
	move.w	#$c,BLTAMOD(a6)
	move.w	#$c,BLTDMOD(a6)
	move.l	#$9f00012,BLTCON0(a6)		; exclusive, backwards
	move.w	#$2d1a,BLTSIZE(a6)		; 180 lines x 26 words
.slut
; scroll
	move.w	Fart(pc),d0
	lsl.w	#2,d0
	move.w	Lage(pc),d1
	add.w	d0,d1
	cmp.w	#260,d1				; 65 = one line of text
	ble.s	.ok
	subi.w	#260,d1
	addi.l	#40,TextPek			; 10 letters further
	move.l	TextPek(pc),a1
	tst.l	(a1)
	bne.s	.ok				; 0 = end
	move.l	#TextTab,TextPek		; start again
.ok
	move.w	d1,Lage
	rts

	include	"part8/vars1.s"

	include	"part8/letters.s"

	include	"part8/tables.s"

	include	"part8/text.s"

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
; (not used)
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

BytSkarm:
	move.l	Ritas(pc),d0
	move.l	Visas(pc),Ritas
	move.l	d0,Visas
	addi.l	#10,d0				; the visible part
	lea	CopPlan(pc),a1
.wait
	move.l	VPOSR(a6),d1
	andi.l	#$1ff00,d1
	cmp.l	#$13600,d1
	bne.s	.wait
	move.w	d0,6(a1)
	swap	d0
	move.w	d0,2(a1)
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

	include	"part8/vars.s"

	include	"part8/sintab.s"

	include	"part8/copper.s"
Logo:						; not interleaved
	incbin	"gfx/part8_logo_320x86x4.raw"	; 13760 bytes
LogoCols:
	dc.w	$0000,$066b,$0227,$0aaf,$0002,$088d,$0449,$0ccf
	dc.w	$0004,$077c,$0338,$0bbf,$0116,$099f,$055a,$0ddf

	include	"part8/buffers.s"
