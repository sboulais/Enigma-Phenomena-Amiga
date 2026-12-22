*----------------------------------------------------------------------------
* Part5.s - 800 dots
* Part 5: a sphere of 800 points (that is the record).
*
* The points don't use any mulu at all when they turn: all products are taken from
* a table of 256*256 bytes and the matrix is written into the code (see part 1). And the
* points on the back of the sphere are not drawn, we only do a third of the work for them.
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
; 3 screens
	lea	Screen1,a0
	move.l	#$1e00,d7
.clear
	clr.l	(a0)+
	subq.l	#1,d7
	bgt.s	.clear
	move.l	#Copper,COP1LC(a6)
	bsr.w	Init
; fade in the blue floor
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
; GO !
	bsr.w	Kor
; and fade out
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

	include	"part5/colours.s"

*----------------------------------------------------------------------------
* Make the table of the lines and the 800 points: 20 rings with 40 points on each.
*----------------------------------------------------------------------------
Init:
	lea	YTab(pc),a0
	move.w	#-128,d0
	move.w	#255,d7
.ytab
	move.w	d0,d1
	muls.w	#40,d1				; 40 bytes on each line
	addi.w	#$1aa4,d1			; from the middle of the screen
	move.w	d1,(a0)+
	addq.w	#1,d0
	dbf	d7,.ytab
	lea	Kula(pc),a0
	lea	SinTab15(pc),a1
	lea	$b4(a1),a2
	move.w	#94,d0				; the first ring, 94 degrees
	move.w	#19,d7				; 20 rings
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
	move.w	#4,d3
	move.w	#39,d6				; 40 points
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
	addi.w	#9,d3				; 9 degrees to the next one
	dbf	d6,.point
	addi.w	#9,d0				; and 9 degrees to the next ring: from pole to pole
	dbf	d7,.ring
; all coordinates * 256, then they are ready for the table
	lea	Kula(pc),a0
	move.w	#$95f,d7
.mul
	move.w	(a0),d0
	lsl.w	#8,d0
	move.w	d0,(a0)+
	dbf	d7,.mul
	rts

*----------------------------------------------------------------------------
* Run it. The points come 40 at a time, stay for 550 frames, and go away again.
*----------------------------------------------------------------------------
Kor:
	move.w	#-1,Antal			; number of points/4 -1
	move.w	#19,d7
.in
	move.w	d7,-(sp)
	bsr.w	RensaSkarm
	addi.w	#10,Antal
	bsr.w	RitaKula
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.in
	move.w	#$225,d7
.stay
	move.w	d7,-(sp)
	bsr.w	RensaSkarm
	bsr.w	RitaKula
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.stay
	move.w	#19,d7
.out
	move.w	d7,-(sp)
	bsr.w	RensaSkarm
	bsr.w	RitaKula
	subi.w	#10,Antal
	bsr.w	BytSkarm
	move.w	(sp)+,d7
	dbf	d7,.out
	move.w	#0,CopPunkt+2			; colour of the points = black
	rts

*----------------------------------------------------------------------------
* The bounce: y = !sin!. Go down to 0 degrees and turn, up to 180 and turn...
*----------------------------------------------------------------------------
Studsa:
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
	addi.w	#180,d0				; only use the lower half
	add.w	d0,d0
	lea	SinTab15(pc),a0
	move.w	0(a0,d0.w),d0
	muls.w	#80,d0				; 80 pixels
	add.l	d0,d0
	swap	d0
	muls.w	#40,d0				; lines -> bytes
	move.w	d0,YPos
	rts

	include	"part5/vars1.s"

*============================================================================
* Turn and draw all points
*============================================================================
RitaKula:
	lea	Kula(pc),a1
	movem.w	Vinklar(pc),d0-d2
	addq.w	#3,d0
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
	move.l	Ritas(pc),a2
	move.w	YPos(pc),d7
	lea	0(a2,d7.w),a2			; up or down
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
; write the matrix into the code. There are 4 copies of the loop
	move.b	$d(a5),P1XZ
	move.b	$f(a5),P1YZ
	move.b	$11(a5),P1ZZ
	move.b	1(a5),P1XX
	move.b	3(a5),P1YX
	move.b	5(a5),P1ZX
	move.b	7(a5),P1XY
	move.b	9(a5),P1YY
	move.b	$b(a5),P1ZY
	move.b	$d(a5),P2XZ
	move.b	$f(a5),P2YZ
	move.b	$11(a5),P2ZZ
	move.b	1(a5),P2XX
	move.b	3(a5),P2YX
	move.b	5(a5),P2ZX
	move.b	7(a5),P2XY
	move.b	9(a5),P2YY
	move.b	$b(a5),P2ZY
	move.b	$d(a5),P3XZ
	move.b	$f(a5),P3YZ
	move.b	$11(a5),P3ZZ
	move.b	1(a5),P3XX
	move.b	3(a5),P3YX
	move.b	5(a5),P3ZX
	move.b	7(a5),P3XY
	move.b	9(a5),P3YY
	move.b	$b(a5),P3ZY
	move.b	$d(a5),P4XZ
	move.b	$f(a5),P4YZ
	move.b	$11(a5),P4ZZ
	move.b	1(a5),P4XX
	move.b	3(a5),P4YX
	move.b	5(a5),P4ZX
	move.b	7(a5),P4XY
	move.b	9(a5),P4YY
	move.b	$b(a5),P4ZY
	lea	YMitt(pc),a5
	move.w	Antal(pc),d7
.punkt
; 4 points in every round. z first: if it is negative we are finished with that point
	movem.w	(a1)+,d0-d2
P1XZ	equ	*+3				; matrix
	move.b	0(a3,d0.w),d5
P1YZ	equ	*+3				; matrix
	add.b	0(a3,d1.w),d5
P1ZZ	equ	*+3				; matrix
	add.b	0(a3,d2.w),d5
	bge.s	.p2				; on the front ?
P1XX	equ	*+3				; matrix
	move.b	0(a3,d0.w),d3			; x
P1YX	equ	*+3				; matrix
	add.b	0(a3,d1.w),d3
P1ZX	equ	*+3				; matrix
	add.b	0(a3,d2.w),d3
	ext.w	d3
P1XY	equ	*+3				; matrix
	move.b	0(a3,d0.w),d4			; y
P1YY	equ	*+3				; matrix
	add.b	0(a3,d1.w),d4
P1ZY	equ	*+3				; matrix
	add.b	0(a3,d2.w),d4
	ext.w	d4
	add.w	d4,d4
	move.w	0(a5,d4.w),d4			; line
	move.b	d3,d5
	asr.w	#3,d3
	add.w	d3,d4				; + x/8
	not.b	d5				; 7-x = bit
	bset.b	d5,0(a2,d4.w)			; PLOT
.p2
	movem.w	(a1)+,d0-d2
P2XZ	equ	*+3				; matrix
	move.b	0(a3,d0.w),d5
P2YZ	equ	*+3				; matrix
	add.b	0(a3,d1.w),d5
P2ZZ	equ	*+3				; matrix
	add.b	0(a3,d2.w),d5
	bge.s	.p3
P2XX	equ	*+3				; matrix
	move.b	0(a3,d0.w),d3
P2YX	equ	*+3				; matrix
	add.b	0(a3,d1.w),d3
P2ZX	equ	*+3				; matrix
	add.b	0(a3,d2.w),d3
	ext.w	d3
P2XY	equ	*+3				; matrix
	move.b	0(a3,d0.w),d4
P2YY	equ	*+3				; matrix
	add.b	0(a3,d1.w),d4
P2ZY	equ	*+3				; matrix
	add.b	0(a3,d2.w),d4
	ext.w	d4
	add.w	d4,d4
	move.w	0(a5,d4.w),d4
	move.b	d3,d5
	asr.w	#3,d3
	add.w	d3,d4
	not.b	d5
	bset.b	d5,0(a2,d4.w)
.p3
	movem.w	(a1)+,d0-d2
P3XZ	equ	*+3				; matrix
	move.b	0(a3,d0.w),d5
P3YZ	equ	*+3				; matrix
	add.b	0(a3,d1.w),d5
P3ZZ	equ	*+3				; matrix
	add.b	0(a3,d2.w),d5
	bge.s	.p4
P3XX	equ	*+3				; matrix
	move.b	0(a3,d0.w),d3
P3YX	equ	*+3				; matrix
	add.b	0(a3,d1.w),d3
P3ZX	equ	*+3				; matrix
	add.b	0(a3,d2.w),d3
	ext.w	d3
P3XY	equ	*+3				; matrix
	move.b	0(a3,d0.w),d4
P3YY	equ	*+3				; matrix
	add.b	0(a3,d1.w),d4
P3ZY	equ	*+3				; matrix
	add.b	0(a3,d2.w),d4
	ext.w	d4
	add.w	d4,d4
	move.w	0(a5,d4.w),d4
	move.b	d3,d5
	asr.w	#3,d3
	add.w	d3,d4
	not.b	d5
	bset.b	d5,0(a2,d4.w)
.p4
	movem.w	(a1)+,d0-d2
P4XZ	equ	*+3				; matrix
	move.b	0(a3,d0.w),d5
P4YZ	equ	*+3				; matrix
	add.b	0(a3,d1.w),d5
P4ZZ	equ	*+3				; matrix
	add.b	0(a3,d2.w),d5
	bge.s	.next
P4XX	equ	*+3				; matrix
	move.b	0(a3,d0.w),d3
P4YX	equ	*+3				; matrix
	add.b	0(a3,d1.w),d3
P4ZX	equ	*+3				; matrix
	add.b	0(a3,d2.w),d3
	ext.w	d3
P4XY	equ	*+3				; matrix
	move.b	0(a3,d0.w),d4
P4YY	equ	*+3				; matrix
	add.b	0(a3,d1.w),d4
P4ZY	equ	*+3				; matrix
	add.b	0(a3,d2.w),d4
	ext.w	d4
	add.w	d4,d4
	move.w	0(a5,d4.w),d4
	move.b	d3,d5
	asr.w	#3,d3
	add.w	d3,d4
	not.b	d5
	bset.b	d5,0(a2,d4.w)
.next
	dbf	d7,.punkt
	bsr.w	Studsa				; new height for the next frame
	rts

	include	"part5/vars2.s"

RensaSkarm:
	move.l	Rensas(pc),a0
	bsr.w	WaitBlit
	move.l	a0,BLTDPT(a6)
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#0,BLTDMOD(a6)
	move.w	#$4014,BLTSIZE(a6)		; 256 lines * 20 words
	rts

*----------------------------------------------------------------------------
* Triple buffer, so the blitter can clear while we draw in another one
*----------------------------------------------------------------------------
BytSkarm:
	bsr.w	WaitVBL
	move.l	Ritas(pc),d0
	move.l	Rensas(pc),Ritas
	move.l	Visas(pc),Rensas
	move.l	d0,Visas
	lea	CopPlan(pc),a0
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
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

	include	"part5/vars.s"

	include	"part5/sintab.s"

	include	"part5/copper.s"

	include	"part5/buffers.s"
