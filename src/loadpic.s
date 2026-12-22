*----------------------------------------------------------------------------
* loadpic.s - picture shown while the main program is loading
* The first thing you see: the picture from cylinder 1. 16 greys, 176*212.
* Shows it, loads the main program with the loader in $41e and fades away.
*----------------------------------------------------------------------------

	include	"hardware.i"

LOADER		equ	$0041e		; the track loader (boot.s)
MAIN		equ	$03b00		; the main program goes here

	org	$35500


Start:
	move.l	#Picture,d0			; put the plane pointers in the copperlist
	lea	CopPlanes(pc),a0
	move.w	#3,d7
.loop
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	move.w	d0,6(a0)
	addq.w	#8,a0
	addi.l	#$1238,d0
	dbf	d7,.loop
	lea	CUSTOM,a6
	move.l	#Copper,COP1LC(a6)
	moveq	#1,d5				; brightness 0-16
	moveq	#15,d2				; 16 steps up
.in
	lea	Palette(pc),a1
	lea	CopCols(pc),a2
	move.w	#4,d6				; 4 bytes between the colours in the copperlist
	move.w	#16,d7
	bsr.w	Fade
	bsr.w	WaitVBL
	addq.w	#1,d5
	dbf	d2,.in
; ladda huvudprogrammet: cylinder 3, $21 tracks
	lea	MAIN.w,a0
	move.w	#3,d0
	move.w	#33,d1
	move.l	#$94637281,d2			; key
	jsr	LOADER.w
	moveq	#16,d5				; full light again
	moveq	#15,d2
.out
	lea	Palette(pc),a1
	lea	CopCols(pc),a2
	move.w	#4,d6
	move.w	#16,d7
	bsr.w	Fade
	bsr.w	WaitVBL
	subq.w	#1,d5
	dbf	d2,.out
	jmp	MAIN.w

*----------------------------------------------------------------------------
* Fade colours: every nibble * d5 / 16
*
*   a1 = colours   a2 = copperlist (COLORxx,value)
*   d5 = light 0-16   d6 = bytes to the next colour   d7 = number of colours
*----------------------------------------------------------------------------
Fade:
	movem.l	d0-d7,-(sp)
	subq.w	#1,d7
.col
	move.w	(a1)+,d0
	moveq	#0,d2
	moveq	#2,d4				; red green blue
	move.w	#$f00,d3			; mask, shifted down to the next nibble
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
	dbf	d7,.col
	movem.l	(sp)+,d0-d7
	rts

*----------------------------------------------------------------------------
* Wait for line $136 and then for $137. Exactly one frame.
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

	include	"loadpic/copper.s"

*----------------------------------------------------------------------------
* 4 planes of 176*212 = $1238 bytes each and then the 16 colours
*----------------------------------------------------------------------------
Picture:					; grabbed as raw
	incbin	"gfx/loadpic_176x212x4.raw"	; 18656 bytes
Palette:					; bara gråskala
	dc.w	$0000,$0fff,$0eee,$0ddd,$0ccc,$0bbb,$0aaa,$0999
	dc.w	$0888,$0777,$0666,$0555,$0444,$0333,$0222,$0111
