*----------------------------------------------------------------------------
* main.s - the main program: music, texts and loading
* E N I G M A   by Phenomena, code by Azatoth
*
* This one stays in memory from $3b00 all the time. It plays the music from the
* interrupt, writes the text between the parts, loads the next part to $35500
* and runs it. The parts know nothing about the music or the loader, they are
* just called with a jsr and return with rts.
*
* Memory:	$400	reset routine (see boot.s)
* 	$41e	the track loader
* 	$3a50	stack, grows down
* 	$3b00	this program, font, text screen and the music
* 	$35500	the running part, up to $7ffff
*----------------------------------------------------------------------------

	include	"hardware.i"

LOADER		equ	$0041e		; the track loader (boot.s)
PART		equ	$35500		; all parts are assembled to $35500
KEY		equ	$72122802	; crypt key of the parts
CIAB_ICR	equ	$d00		; from $bfd000
CIAB_CRA	equ	$e00
CIAB_TALO	equ	$400
CIAB_TAHI	equ	$500
; player variables, a6 = MusVars
mt_speed	equ	1		; frames per step
mt_break	equ	2		; byte bit 0 = no pattern break
mt_dma		equ	4		; word for DMACON, high byte is always $80
mt_pos		equ	6		; *2
mt_row		equ	8		; step*3
; one channel. The four channels lie 6 bytes apart, and the variables in four
; tables of 24 bytes. So a2 goes on with 6 bytes to reach the next channel.
ch_note		equ	0
ch_sample	equ	1
ch_cmd		equ	2
ch_param	equ	3
ch_volume	equ	4
ch_period	equ	$18
ch_target	equ	$1a		; where tone portamento goes
ch_slide	equ	$1c
ch_vibrato	equ	$30
ch_vibpos	equ	$31
ch_dir		equ	$32
ch_loopptr	equ	$48
ch_looplen	equ	$4c
ac_len		equ	4		; audio channel registers
ac_per		equ	6
ac_vol		equ	8
sm_len		equ	4		; sample table: ptr, length, volume, repeat ptr, replen, repeat start
sm_loopptr	equ	8
sm_loopstart	equ	14

	org	$3b00


Start:
	move.l	sp,OldStack			; the interrupt needs it to leave a part
; gör en copperlista: en wait och en färg för varje rad
	jsr	InitMusic
	lea	RegnCop(pc),a0
	moveq	#44,d0				; första raden
	move.w	#211,d7				; 212 rader
.loop
	move.b	d0,(a0)+
	move.b	#9,(a0)+			; $xx09,$fffe
	move.l	#$fffe0182,(a0)+		; COLOR01
	clr.w	(a0)+
	addq.w	#1,d0
	dbf	d7,.loop
	move.l	#Screen,d0
	move.w	d0,PlaneLo+2
	swap	d0
	move.w	d0,PlaneHi+2
	lea	CUSTOM,a6
	move.l	#VblInt,VEC_LEVEL3.w		; music and mouse in the vbl interrupt
	move.w	#$7fff,INTREQ(a6)		; clear requests all
	move.w	#$e020,INTENA(a6)		; level 3 vbl and level 6 (cia-b timer a)
	move.l	#Copper,COP1LC(a6)

*----------------------------------------------------------------------------
* 1. the intro
* Every part begins with the address of the NEXT one, if the left mouse button
* gets pressed the interrupt jumps there.
*----------------------------------------------------------------------------
Part1:
	move.l	#Part2,NextPart
	moveq	#21,d0				; cylinder 21, 8 tracks
	moveq	#8,d1
	bsr.w	LoadPart
	bsr.w	RunPart

*----------------------------------------------------------------------------
* 2. the cube with something on every side
*----------------------------------------------------------------------------
Part2:
	move.l	#Part3,NextPart
	lea	Text2(pc),a0
	move.w	#160,d0				; x and y of the middle
	move.w	#106,d1
	bsr.w	SkrivText
	moveq	#28,d0				; cylinder 28, 3 tracks
	moveq	#3,d1
	bsr.w	LoadPart
	move.w	#50,d7				; vänta en sekund till
	bsr.w	Pause
	bsr.w	TaBortText			; bort med texten
	bsr.w	RunPart

*----------------------------------------------------------------------------
* 3. the trip to mars
*----------------------------------------------------------------------------
Part3:
	move.l	#Part4,NextPart
	lea	Text3(pc),a0
	move.w	#160,d0
	move.w	#106,d1
	bsr.w	SkrivText
	moveq	#25,d0				; cylinder 25, 4 tracks
	moveq	#4,d1
	bsr.w	LoadPart
	move.w	#100,d7
	bsr.w	Pause
	bsr.w	TaBortText
	bsr.w	RunPart

*----------------------------------------------------------------------------
* 4. the lightsourced world
*----------------------------------------------------------------------------
Part4:
	move.l	#Part5,NextPart
	lea	Text4(pc),a0
	move.w	#160,d0
	move.w	#109,d1
	bsr.w	SkrivText
	moveq	#31,d0				; cylinder 31, 3 tracks
	moveq	#3,d1
	bsr.w	LoadPart
	move.w	#100,d7
	bsr.w	Pause
	bsr.w	TaBortText
	bsr.w	RunPart

*----------------------------------------------------------------------------
* 5. 800 points
*----------------------------------------------------------------------------
Part5:
	move.l	#Part6,NextPart
	lea	Text5(pc),a0
	move.w	#160,d0
	move.w	#106,d1
	bsr.w	SkrivText
	moveq	#33,d0				; cylinder 33, 2 tracks
	moveq	#2,d1
	bsr.w	LoadPart
	move.w	#150,d7
	bsr.w	Pause
	bsr.w	TaBortText
	bsr.w	RunPart

*----------------------------------------------------------------------------
* 6. the line sphere
*----------------------------------------------------------------------------
Part6:
	move.l	#Part7,NextPart
	lea	Text6(pc),a0
	move.w	#160,d0
	move.w	#109,d1
	bsr.w	SkrivText
	moveq	#30,d0				; cylinder 30, 2 tracks
	moveq	#2,d1
	bsr.w	LoadPart
	move.w	#150,d7
	bsr.w	Pause
	bsr.w	TaBortText
	bsr.w	RunPart

*----------------------------------------------------------------------------
* 7. ollesboll
*----------------------------------------------------------------------------
Part7:
	move.l	#Part8,NextPart
	lea	Text7(pc),a0
	move.w	#160,d0
	move.w	#106,d1
	bsr.w	SkrivText
	moveq	#27,d0				; cylinder 27, 2 tracks
	moveq	#2,d1
	bsr.w	LoadPart
	move.w	#150,d7
	bsr.w	Pause
	bsr.w	TaBortText
	bsr.w	RunPart

*----------------------------------------------------------------------------
* 8. star wars scroll
*----------------------------------------------------------------------------
Part8:
	move.l	#Part9,NextPart
	lea	Text8(pc),a0
	move.w	#160,d0
	move.w	#103,d1
	bsr.w	SkrivText
	moveq	#34,d0				; cylinder 34, 6 tracks
	moveq	#6,d1
	bsr.w	LoadPart
	move.w	#150,d7
	bsr.w	Pause
	bsr.w	TaBortText
	bsr.w	RunPart

*----------------------------------------------------------------------------
* 9. the raytraced fractal
* 54 tracks! No extra pause here, the loading takes long enough...
*----------------------------------------------------------------------------
Part9:
	move.l	#Part10,NextPart
	lea	Text9(pc),a0
	move.w	#160,d0
	move.w	#106,d1
	bsr.w	SkrivText
	moveq	#41,d0				; cylinder 41, 54 tracks
	moveq	#54,d1
	bsr.w	LoadPart
	bsr.w	TaBortText
	bsr.w	RunPart

*----------------------------------------------------------------------------
* 10. rumours
*----------------------------------------------------------------------------
Part10:
	move.l	#TheEnd,NextPart
	lea	Text10(pc),a0
	move.w	#160,d0
	move.w	#106,d1
	bsr.w	SkrivText
	moveq	#68,d0				; cylinder 68, 6 tracks
	moveq	#6,d1
	bsr.w	LoadPart
	move.w	#100,d7
	bsr.w	Pause
	bsr.w	TaBortText
	bsr.w	RunPart

*----------------------------------------------------------------------------
* Slut! Everything off and reset the machine. The reset puts the rom back at
* address 0, so jmp 2 = the cold start of the rom. The jmp is already in the
* prefetch when the memory goes away. (And then the PHA routine is waiting...)
*----------------------------------------------------------------------------
TheEnd:
	move.w	#-1,Loading			; no mouse now
	move.w	#$7fff,INTENA(a6)		; interrupts all
	move.w	#$7fff,DMACON(a6)		; disable all
	lea	$2.w,a0
	reset
	jmp	(a0)

*----------------------------------------------------------------------------
* Load a part to $35500.	d0 = cylinder, d1 = tracks
* The mouse is locked meanwhile, you can't leave the loader in the middle of
* a track.
*----------------------------------------------------------------------------
LoadPart:
	move.w	#-1,Loading
	move.l	#KEY,d2
	lea	PART,a0				; hit ska den
	jsr	LOADER.w
	rts

*----------------------------------------------------------------------------
* Run the part and put our own copperlist back afterwards.
*----------------------------------------------------------------------------
RunPart:
	clr.w	Loading				; now you may press the mouse
	movem.l	d0-d7/a0-a6,-(sp)
	jsr	PART
	movem.l	(sp)+,d0-d7/a0-a6
	move.l	#Copper,COP1LC(a6)
	rts

*----------------------------------------------------------------------------
* Wait d7 frames.
*----------------------------------------------------------------------------
Pause:
	subq.w	#1,d7
.loop
	bsr.w	WaitVBL
	dbf	d7,.loop
	rts

*============================================================================
* VBL interrupt, once every frame.
*
* Left mouse button = next part: put the interrupted status register back,
* throw away the whole stack and jump right out of the interrupt to the
* address in NextPart. No rte needed! The part gets no chance to clean up.
*============================================================================
VblInt:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr.w	PlayMusic			; play the music
	move.w	#$20,CUSTOM+INTREQ		; clear requests VERTB
	movem.l	(sp)+,d0-d7/a0-a6
	subq.w	#1,MouseDelay			; not too fast on the button
	bgt.s	.no
	move.w	#1,MouseDelay
	btst.b	#6,CIAAPRA			; mouse ?
	bne.s	.no
	tst.l	NextPart			; somewhere to go ?
	beq.s	.no
	tst.w	Loading				; loading ?
	bne.s	.no
	move.w	#100,MouseDelay			; 2 seconds to the next press
	lea	CUSTOM,a6
	move.l	#Copper,COP1LC(a6)
	move.w	(sp),sr				; interrupts on again
	move.l	OldStack(pc),sp			; forget everything on the stack
	move.l	NextPart(pc),a0
	jmp	(a0)
.no
	rte
MouseDelay:					; the first 5 seconds you can't press
	dc.w	$00fa

*============================================================================
* Write a text in the middle of the screen, any number of lines.
*
* a0 = text	0 = new line, 1 = the end
* d0 = x of the middle	d1 = y of the middle
*
* Pass 1 adds the widths of the letters to get the left edge of each line,
* pass 2 draws the letters with the blitter. Last it is faded up from black to
* blue.
*============================================================================
SkrivText:
	bsr.w	WaitVBL
	bsr.w	WaitBlit
	move.l	#Screen,BLTDPT(a6)		; rensa skärmen
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#0,BLTDMOD(a6)
	move.w	#$3514,BLTSIZE(a6)		; 212 lines x 20 words
	lea	(a0),a1				; pass 1
	lea	LineX(pc),a2			; x for each line
	lea	CharTab(pc),a3
	moveq	#0,d2				; bredd
	moveq	#0,d3				; höjd
.width
	move.b	(a1)+,d4
	cmp.b	#1,d4
	beq.s	.end
	bgt.s	.letter
	lsr.w	#1,d2				; half the width to the left of the middle
	neg.w	d2
	add.w	d0,d2
	move.w	d2,(a2)+
	addi.w	#27,d3				; next line, 27 down
	moveq	#0,d2
	bra.s	.width
.letter
	ext.w	d4
	subi.w	#32,d4
	lsl.w	#2,d4
	add.w	2(a3,d4.w),d2			; add the width
	bra.s	.width
.end
	lsr.w	#1,d2
	neg.w	d2
	add.w	d0,d2
	move.w	d2,(a2)+
	addi.w	#25,d3
	lsr.w	#1,d3
	sub.w	d3,d1
	lea	LineX(pc),a1
	move.w	(a1)+,d0
.draw
	move.b	(a0)+,d2
	cmp.b	#1,d2
	beq.w	.fade
	bgt.s	.char
	move.w	(a1)+,d0			; new line
	addi.w	#27,d1
	bra.s	.draw
.char
	lea	CharTab(pc),a2
	lea	Font,a3
	ext.w	d2
	subi.w	#32,d2
	lsl.w	#2,d2
	move.w	2(a2,d2.w),d6			; width
	move.w	0(a2,d2.w),d2			; where in the font
	lea	0(a3,d2.w),a3
; copy it to a buffer with an extra word on the right for the shift
	lea	CharBuf(pc),a4
	move.w	#19,d7				; 20 lines high
.copy
	move.l	(a3),(a4)+
	clr.w	(a4)+
	lea	$28(a3),a3
	dbf	d7,.copy
	lea	Screen,a3
	lea	CharBuf(pc),a4
	move.w	d0,d2
	move.w	d1,d3
	move.b	d2,d4
	mulu.w	#40,d3
	lsr.w	#4,d2
	add.w	d2,d2
	add.w	d2,d3
	lea	0(a3,d3.w),a3
	andi.w	#$f,d4
	ror.w	#4,d4
	move.w	d4,d5
	ori.w	#$fca,d5			; A is mask and picture, minterm $ca
	bsr.w	WaitBlit
	move.l	#$220000,BLTCMOD(a6)
	move.l	#$22,BLTAMOD(a6)
	move.l	a3,BLTCPT(a6)
	move.l	a4,BLTBPT(a6)
	move.l	a4,BLTAPT(a6)
	move.l	a3,BLTDPT(a6)
	move.w	d5,BLTCON0(a6)
	move.w	d4,BLTCON1(a6)
	move.w	#$503,BLTSIZE(a6)		; 20 lines, 3 words
	add.w	d6,d0				; nästa bokstav
	bra.w	.draw

*----------------------------------------------------------------------------
* tona upp: hela regnbågslistan får samma blå färg, 3 frames per step
*----------------------------------------------------------------------------
.fade
	lea	BlueTab(pc),a1
	moveq	#14,d0
.step
	bsr.w	WaitVBL
	bsr.w	WaitVBL
	bsr.w	WaitVBL
	lea	RegnCop+6(pc),a0
	move.w	(a1)+,d1
	move.w	#211,d7				; all lines
.line
	move.w	d1,(a0)
	addq.w	#8,a0
	dbf	d7,.line
	dbf	d0,.step
	rts

	include	"main/tables.s"

*============================================================================
* Take away the text: a flash of light runs through the copperlist from the
* bottom to the top, blue - white - red - black. The screen is cut into groups
* of 9 lines, each group runs through FlashTab one step after the group below.
*============================================================================
TaBortText:
	lea	GroupPos(pc),a1
	move.w	#22,d7				; 23 groups
.clr
	clr.w	(a1)+
	dbf	d7,.clr
	moveq	#1,d6				; number of groups that have started
	lea	FlashTab(pc),a3
.frame
	bsr.w	WaitVBL
	lea	RegnCop+1630(pc),a1		; lowest group
	lea	GroupPos(pc),a2
	moveq	#0,d4				; flag: anyone still alive ?
	move.w	d6,d7
	subq.w	#1,d7
.group
	addq.w	#2,(a2)				; one step (word) further
	move.w	(a2)+,d0
	lea	0(a3,d0.w),a4
	cmp.l	#FlashEnd,a4			; this one is ready ?
	bgt.s	.next
	lea	(a1),a5
	move.w	#8,d5				; 9 lines
.line
	move.w	(a4)+,(a5)
	addq.w	#8,a5
	dbf	d5,.line
	move.w	#-1,d4				; still something to do
.next
	lea	-$48(a1),a1			; 9 lines up
	dbf	d7,.group
	cmp.w	#23,d6				; start one more group ?
	bge.s	.test
	addq.w	#1,d6
.test
	tst.w	d4
	bne.s	.frame
	bsr.w	WaitVBL
	bsr.w	WaitBlit
	move.l	#Screen,BLTDPT(a6)		; and clear the screen
	move.l	#$1000000,BLTCON0(a6)		; channels D, D=0 (clear)
	move.w	#0,BLTDMOD(a6)
	move.w	#$3514,BLTSIZE(a6)		; 212 lines x 20 words
	rts

	include	"main/flash.s"

*----------------------------------------------------------------------------
* Wait for the next frame: first until line $100, then until it has passed.
*----------------------------------------------------------------------------
WaitVBL:
	move.l	d0,-(sp)
.wait
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmp.l	#Musik+28914,d0
	bne.s	.wait
.past
	move.l	VPOSR(a6),d0
	andi.l	#$1ff00,d0
	cmp.l	#Musik+28914,d0
	beq.s	.past
	move.l	(sp)+,d0
	rts

WaitBlit:
	btst.b	#6,DMACONR(a6)
	bne.s	WaitBlit
	rts
Loading:					; <>0 = don't jump out now
	dc.w	$0000
NextPart:					; here we go if you press the mouse
	dc.l	$00000000
OldStack:
	dc.l	$00000000

	include	"main/texts.s"

	include	"main/copper.s"

	include	"main/replay.s"

	include	"main/data.s"
