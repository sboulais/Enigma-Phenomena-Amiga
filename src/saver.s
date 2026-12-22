*----------------------------------------------------------------------------
* saver.s - track saver
* The track saver.
*
* This is not used by the demo. It is what I used to write the demo: load the
* data in the memory, call this, and it goes straight to the tracks. No dos.
*
* It is still here because I wrote the bootblock from a buffer with a whole track in
* it, and the saver was assembled right after the bootblock ($400 + 12 bytes). So it has
* saved itself... and even the MFM buffer after it, with the first sectors of this
* track. (build.py makes them)
*
* a0 = data	d0 = cylinder	d1 = number of tracks (first side, second side, step)
*----------------------------------------------------------------------------

	include	"hardware.i"

MFMBUF		equ	$202fe		; the buffer comes right after the program

	org	$1ff44


Save:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a6
	lea	CIABPRB,a5
	lea	CIAAPRA,a4
	move.w	#$1002,INTENA(a6)		; no disk interrupts
	move.w	#$8210,DMACON(a6)		; disk dma
	bsr.w	MotorOn
	tst.w	Cylinder			; do we know where the head is ?
	bge.s	.known
	bsr.w	Noll
.known
	bsr.w	Sok
	bsr.w	Paus
	bclr.b	#1,(a5)				; step inwards
	subq.w	#1,d1
.cyl
	bsr.w	Paus
	bset.b	#2,(a5)				; first side
	bsr.w	KodaSpar			; data -> mfm
	bsr.w	SkrivSpar			; write it
	subq.w	#1,d1				; ready ?
	blt.s	.done
	bsr.w	Paus
	bclr.b	#2,(a5)				; the other side
	addq.w	#1,Spar
	bsr.w	KodaSpar
	bsr.w	SkrivSpar
	subq.w	#1,d1
	blt.s	.done
	bsr.w	Paus
	bsr.w	Steg				; next cylinder
	addq.w	#1,Cylinder
	addq.w	#1,Spar
	bra.s	.cyl
.done
	bsr.w	MotorOff
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*============================================================================
* Make the MFM of one track.	a0 = data, comes back pointing at the next track
*============================================================================
KodaSpar:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	MFMBUF(pc),a1
	move.w	Spar(pc),d0
	ext.l	d0
	move.l	d0,d4
	move.l	a0,a2
	move.l	a1,a3
	moveq	#11,d2				; 11 sectors
	clr.w	d3
.sector
	move.w	#$ff00,d0			; $ff, track, sector, sectors to the gap
	move.b	d4,d0
	swap	d0
	move.w	d3,d0
	lsl.w	#8,d0
	move.b	d2,d0
	move.l	a2,a0
	move.l	a3,a1
	bsr.w	KodaSektor
	lea	$440(a3),a3			; one sector is $440 bytes in MFM
	lea	$200(a2),a2
	addq.w	#1,d3
	subq.w	#1,d2
	bne.s	.sector
	movem.l	(sp)+,d0-d7/a0-a6
	lea	$1600(a0),a0
	rts

*----------------------------------------------------------------------------
* One sector:	a0 = data	a1 = mfm	d0 = info
*
* 0	2 zeros
* 4	$4489,$4489	sync
* 8	info		odd bits, even bits
* $10	16 zeros	(label)
* $30	checksum of the header
* $38	checksum of the data
* $40	512 bytes	first all odd bits and then all even
*----------------------------------------------------------------------------
KodaSektor:
	movem.l	d2/a2/a4,-(sp)
	move.l	a1,a4
	move.l	a0,a2
	move.l	d0,d2
	moveq	#0,d0
	lea	(a4),a0
	bsr.w	KodaLong
	move.l	#$44894489,4(a4)		; sync
	move.l	d2,d0
	lea	8(a4),a0
	bsr.w	KodaLong
	moveq	#3,d2				; 4 empty longwords
.label
	moveq	#0,d0
	bsr.w	KodaLong
	dbf	d2,.label
	lea	8(a4),a0			; header checksum
	moveq	#40,d1
	bsr.w	Summa
	lea	$30(a4),a0
	bsr.w	KodaLong
	move.l	#$200,d0			; the data, with the blitter
	lea	(a2),a0
	lea	$40(a4),a1
	bsr.w	KodaBlock
	lea	$40(a4),a0			; and the checksum of it
	move.w	#$400,d1
	bsr.w	Summa
	lea	$38(a4),a0
	bsr.w	KodaLong
	movem.l	(sp)+,d2/a2/a4
	rts

*----------------------------------------------------------------------------
* checksum:	a0 = mfm	d1 = bytes
*----------------------------------------------------------------------------
Summa:
	move.l	d2,-(sp)
	lsr.w	#2,d1
	subq.w	#1,d1
	moveq	#0,d0
.loop
	move.l	(a0)+,d2
	eor.l	d2,d0
	dbf	d1,.loop
	andi.l	#$55555555,d0
	move.l	(sp)+,d2
	rts

*----------------------------------------------------------------------------
* set the first clock bit of a byte right, it depends on the bit before
*----------------------------------------------------------------------------
FixKlocka:
	move.b	(a0),d0
	btst.b	#0,-1(a0)
	bne.s	.one
	btst.l	#6,d0
	bne.s	.ok
	bset.l	#7,d0
	bra.s	.set
.one
	bclr.l	#7,d0
.set
	move.b	d0,(a0)
.ok
	rts

*----------------------------------------------------------------------------
* one longword -> 2 longwords MFM at a0
*----------------------------------------------------------------------------
KodaLong:
	movem.l	d2-d3,-(sp)
	move.l	d0,d3
	lsr.l	#1,d0
	bsr.w	KodaHalva
	move.l	d3,d0
	bsr.w	KodaHalva
	bsr.s	FixKlocka
	movem.l	(sp)+,d2-d3
	rts

KodaHalva:
	andi.l	#$55555555,d0
	move.l	d0,d2				; clock bits: 1 between two zeros
	eori.l	#$55555555,d2
	move.l	d2,d1
	lsl.l	#1,d2
	lsr.l	#1,d1
	bset.l	#31,d1
	and.l	d2,d1
	or.l	d1,d0
	btst.b	#0,-1(a0)			; bit before was 1 ?
	beq.s	.ok2
	bclr.l	#31,d0
.ok2
	move.l	d0,(a0)+
	rts

*----------------------------------------------------------------------------
* d0 bytes from a0 -> MFM at a1. (This is how trackdisk.device in the rom does it)
*----------------------------------------------------------------------------
KodaBlock:
	movem.l	d2/a5,-(sp)
	move.w	d0,d1				; words * 64 + 8
	lsl.w	#2,d1
	ori.w	#8,d1
	move.w	d1,d2
	movem.l	d0-d1/a0-a1/a5,-(sp)
	move.l	a0,d1
	move.l	a1,a5
	lea	CUSTOM,a0
	bsr.w	VantaBlit
	bsr.w	BlitKoda
	movem.l	(sp)+,d0-d1/a0-a1/a5		; the clock bits at the edges
	move.l	d0,d1
	move.l	a1,a0
	bsr.w	FixKlocka
	add.l	d1,a0
	bsr.w	FixKlocka
	add.l	d1,a0
	bsr.w	FixKlocka
	movem.l	(sp)+,d2/a5
	rts

BlitKoda:
	bsr.w	InitBlit
	move.l	d1,$4c(a0)			; 1. odd bits: a>>1, and the clock bits
	move.l	d1,$50(a0)
	move.l	a5,$54(a0)
	move.w	#$1db1,$40(a0)
	move.w	#0,$42(a0)
	bsr.w	StartaBlit
	move.l	a5,$4c(a0)			; 2. put them together
	move.l	d1,$50(a0)
	move.l	a5,$54(a0)
	move.w	#$2d8c,$40(a0)
	bsr.w	StartaBlit
	movem.l	d0-d1/a5,-(sp)			; 3. even bits, backwards with a<<1
	add.l	d0,d1
	subq.l	#2,d1
	add.l	d0,a5
	add.l	d0,a5
	subq.l	#2,a5
	move.l	d1,$4c(a0)
	move.l	d1,$50(a0)
	move.l	a5,$54(a0)
	move.w	#$db1,$40(a0)
	move.w	#$1002,$42(a0)
	bsr.w	StartaBlit
	movem.l	(sp)+,d0-d1/a5
	movem.l	d0-d1/a5,-(sp)			; 4. and their clock bits
	add.l	d0,a5
	move.l	a5,$4c(a0)
	move.l	d1,$50(a0)
	move.l	a5,$54(a0)
	move.w	#$1d8c,$40(a0)
	move.w	#0,$42(a0)
	bsr.w	StartaBlit
	movem.l	(sp)+,d0-d1/a5
	rts

StartaBlit:
	move.w	d2,CUSTOM+BLTSIZE

VantaBlit:
	btst.b	#14,CUSTOM+DMACONR
	bne.s	VantaBlit
	rts

InitBlit:
	movem.l	d0/a1,-(sp)
	moveq	#0,d0
	lea	$44(a0),a1
	move.l	#-1,(a1)
	lea	$62(a0),a1
	move.l	d0,(a1)+
	move.w	d0,(a1)+
	addq.l	#8,a1
	move.w	#$5555,(a1)			; mask: every second bit
	movem.l	(sp)+,d0/a1
	rts

*----------------------------------------------------------------------------
* write the buffer
*----------------------------------------------------------------------------
SkrivSpar:
	move.l	#MFMBUF,DSKPT(a6)
	move.w	#2,INTREQ(a6)			; clear dskblk
	move.w	#$7f00,ADKCON(a6)		; adkcon
	move.w	#$8100,ADKCON(a6)		; MFM, fast
	move.w	#$4000,DSKLEN(a6)
	cmpi.w	#80,Spar			; the inner tracks need precompensation
	bcs.s	.noprecomp
	move.w	#$a000,ADKCON(a6)
.noprecomp
	move.w	#$d8ba,DSKLEN(a6)		; twice = go !
	move.w	#$d8ba,DSKLEN(a6)
.wait
	move.w	INTREQR(a6),d0
	andi.w	#2,d0
	beq.s	.wait
	move.w	#$4000,DSKLEN(a6)
	rts

VantaKlar:
	btst.b	#5,(a4)
	bne.s	VantaKlar
	rts

MotorOn:
	bset.b	#3,(a5)
	bclr.b	#7,(a5)
	bclr.b	#3,(a5)
	bsr.w	Paus
	bsr.s	VantaKlar
	rts

MotorOff:
	bsr.w	Paus
	bset.b	#3,(a5)
	bset.b	#7,(a5)
	bclr.b	#3,(a5)
	rts

*----------------------------------------------------------------------------
* search for cylinder 0
*----------------------------------------------------------------------------
Noll:
	bset.b	#1,(a5)
.step
	btst.b	#4,(a4)
	beq.s	.there
	bsr.w	Steg
	bra.s	.step
.there
	clr.w	Cylinder
	rts

*----------------------------------------------------------------------------
* go to cylinder d0
*----------------------------------------------------------------------------
Sok:
	bsr.w	Paus
	bclr.b	#1,(a5)
	move.w	#1,d3
	sub.w	Cylinder(pc),d0
	beq.s	.framme
	bgt.s	.in
	bset.b	#1,(a5)				; outwards
	neg.w	d3
	neg.w	d0
.in
	subq.w	#1,d0
.steg
	bsr.w	Steg
	add.w	d3,Cylinder
	dbf	d0,.steg
.framme
	move.w	Cylinder(pc),d3
	add.w	d3,d3
	move.w	d3,Spar
	rts

*----------------------------------------------------------------------------
* wait a little. (a loop, not so good on fast processors)
*----------------------------------------------------------------------------
Paus:
	move.w	#$2133,d7
.loop2
	dbf	d7,.loop2
	rts

Steg:
	bclr.b	#0,(a5)
	nop
	nop
	nop
	bset.b	#0,(a5)
	move.w	#3000,d7
.loop3
	dbf	d7,.loop3
	bsr.w	VantaKlar
	rts
Spar:
	dc.w	$0000
Cylinder:					; <0 = don't know
	dc.w	$0000
