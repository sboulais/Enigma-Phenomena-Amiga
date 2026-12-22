*----------------------------------------------------------------------------
* boot.s - the boot block and the MFM loader
* The boot block, $400 bytes. The boot rom loads it anywhere in memory and
* jumps to $c. It
*   1. gets supervisor mode the short way (trap #0),
*   2. leaves a nice surprise for everybody who resets a machine with
*      extra memory (see PhaRutin),
*   3. moves the loader down to $41e where it stays for the whole demo,
*   4. loads the picture from cylinder 1 and jumps into it.
*
* Checksumman måste stämma, annars vägrar romen boota !
*----------------------------------------------------------------------------

	include	"hardware.i"

STACK		equ	$03a50		; our stack, the mini copperlist sits on top of it
PICTURE		equ	$35500		; everything gets loaded to $35500
LOADER		equ	$41e		; here lives the loader during the demo
ColdCapture	equ	$2a		; exec.library: the reset hook
ChkSum		equ	$52		; exec.library: checksum of $22-$51
PHA		equ	$400		; the reset routine goes here
MFMBUF		equ	PhaRutin-Loader+LOADER	; raw track buffer, right after the loader

	org	$0

BootBlock:					; old file system
	dc.b	"DOS",$00
	dc.l	$6df48d44
	dc.l	$00000370

BootStart:
; a0 -> supervisor code, let the trap #0 vector point at it
	lea	Supervisor(pc),a0
	move.l	a0,VEC_TRAP0.w
	trap	#0				; hoppla, now in supervisor mode

	include	"boot/text.s"

Supervisor:
	move.l	#STACK,sp			; the old stack is history
	lea	CUSTOM,a6
.wait
	move.l	VPOSR(a6),d0			; wait for line $137, no flicker
	andi.l	#$1ff00,d0
	cmp.l	#$13700,d0
	bne.s	.wait
; allt av: dma och interrupts
	move.w	#$7fff,DMACON(a6)		; disable all
	move.w	#$7fff,INTENA(a6)		; interrupts all
	lea	PhaEnd(pc),a0
	lea	STACK.w,a1
	move.w	#6-1,d7
.copy
	move.w	(a0)+,(a1)+			; flytta copperlistan
	dbf	d7,.copy
	move.l	#STACK,COP1LC(a6)
	move.w	#$83c0,DMACON(a6)		; bitplane, copper, blitter

*----------------------------------------------------------------------------
* Extra memory? With only chip memory exec.library sits below $80000 and gets
* overwritten by the demo anyway. If it is above, the exec base survives a
* reset, so we put our own routine in ColdCapture and fix the checksum ($52)
* of exec so the rom believes in it.
*----------------------------------------------------------------------------
.extra
	move.l	$4.w,a6				; exec base
	cmp.l	#$80000,a6			; in chip memory ?
	blt.s	.loader				; ja, strunta i det
	lea	PHA.w,a1
	move.l	a1,ColdCapture(a6)		; the rom calls this after a reset
	moveq	#0,d1
	lea	$22(a6),a0
	move.w	#23-1,d7			; add up $22-$4f
.loop
	add.w	(a0)+,d1
	dbf	d7,.loop
	not.w	d1
	move.w	d1,ChkSum(a6)
	lea	PhaRutin(pc),a0
	move.w	#(PhaEnd-PhaRutin)/2-1,d7
.copy2
	move.w	(a0)+,(a1)+
	dbf	d7,.copy2
.loader
	lea	Loader(pc),a0
	lea	LOADER.w,a1
	move.w	#(PhaRutin-Loader)/2-1,d7
.copy3
	move.w	(a0)+,(a1)+
	dbf	d7,.copy3
; ladda bilden: cylinder 1, 4 tracks
	lea	PICTURE,a0
	move.w	#1,d0
	move.w	#4,d1
	move.l	#$94637281,d2			; key for eor
	move.l	#PICTURE,(sp)			; "return address" of the loader = the picture
	jmp	LOADER.w

	include	"boot/loader.s"

	include	"boot/copper.s"
