*----------------------------------------------------------------------
* loader.s - trackdisk loader, no OS
*----------------------------------------------------------------------

*============================================================================
* The loader. Reads whole tracks in MFM with the hardware.
*
*   in:  a0 = destination   d0 = cylinder (0-79)   d1 = number of tracks
*        d2 = crypt key, every long word gets eor:ed with it
*
* Copied to $41e, so all variables that are written use absolute addresses in
* the copy. Side 0 is read first, then side 1, then a step inwards.
* Om ett spår inte går att läsa försöker den 5 gånger, sen struntar den i det.
*============================================================================
Loader:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a6
	lea	CIABPRB,a5			; a5 = drive control
	lea	CIAAPRA,a4			; a4 = drive status
; disk block interrupt off, disk dma on
	move.w	#$1002,INTENA(a6)		; interrupts DSKBLK+DSKSYN
	move.w	#$8210,DMACON(a6)		; enable DISK+MASTER
	move.l	d2,Key-Loader+LOADER
	bsr.w	MotorOn
	tst.w	Track-Loader+LOADER
.seek
	bge.s	.skip
	bsr.w	Track0
.skip
	bsr.w	Seek
	bclr.b	#1,(a5)				; step inwards
.cyl
	bset.b	#2,(a5)				; side 0
	move.w	#5,Retry-Loader+LOADER
.loop
	bsr.w	ReadTrack
	bsr.w	Decode
	beq.s	.skip2
	subq.w	#1,Retry-Loader+LOADER
	bgt.s	.loop
.skip2
	subq.w	#1,d1
	ble.s	.done
	bclr.b	#2,(a5)				; side 1
	move.w	#5,Retry-Loader+LOADER
.loop2
	bsr.w	ReadTrack
	bsr.w	Decode
	beq.s	.skip3
	subq.w	#1,Retry-Loader+LOADER
	bgt.s	.loop2
.skip3
	bsr.w	Step
	bsr.w	StepWait
	addq.w	#1,Track-Loader+LOADER
	subq.w	#1,d1
	bgt.s	.cyl
.done
	bsr.w	MotorOff
	movem.l	(sp)+,d0-d7/a0-a6
	rts

*----------------------------------------------------------------------------
* Decode the track in the MFM buffer: 11 sectors in any order.
* out: d0 = 0 and a0 moved $1600 bytes, or d0 = -1 if a checksum was wrong
*----------------------------------------------------------------------------
Decode:
	movem.l	d0-d7/a1-a6,-(sp)
	moveq	#10,d5
	moveq	#0,d6				; d6 = error flag
	lea	MFMBuf(pc),a1
	move.l	#$55555555,d4			; mask for the clock bits
.sync
	cmpi.w	#$4489,(a1)+
	bne.s	.sync
	cmpi.w	#$4489,(a1)
	beq.s	.sync
; sector header: format, track, sector, sectors to gap
	move.l	(a1)+,d0
	and.l	d4,d0
	add.l	d0,d0				; odd bits
	move.l	(a1)+,d1
	and.l	d4,d1
	or.l	d1,d0
	add.w	d0,d0				; sector*2 in the high byte = sector*512 !
	andi.w	#$1e00,d0
	lea	0(a0,d0.w),a2			; where to put the sector
	add.w	#36,a1				; skip the os recovery info
	move.l	(a1)+,d0			; header checksum
	moveq	#9,d7
	lea	-$30(a1),a3
	bsr.w	CheckSum
	beq.s	.headok
	moveq	#-1,d6
.headok
	addq.w	#4,a1
	move.l	(a1)+,d2			; data checksum
	move.l	Key(pc),d7			; the key
	lea	$200(a1),a4			; a1 = odd bits, a4 = even bits
	moveq	#127,d3
.data
	move.l	(a4)+,d1
	eor.l	d1,d2
	move.l	(a1)+,d0
	eor.l	d0,d2
	and.l	d4,d0
	add.l	d0,d0
	and.l	d4,d1
	or.l	d1,d0
	eor.l	d7,d0				; decrypt on the fly
	move.l	d0,(a2)+
	dbf	d3,.data
	and.l	d4,d2
	beq.s	.dataok
	moveq	#-1,d6
.dataok
	dbf	d5,.sync
	tst.b	d6
	beq.s	.ok
	moveq	#-1,d0
	movem.l	(sp)+,d0-d7/a1-a6
	rts
.ok
	add.l	#$1600,a0
	moveq	#0,d0
	movem.l	(sp)+,d0-d7/a1-a6
	rts

*----------------------------------------------------------------------------
* Checksum of d7+1 long words from a3, d0 gets zero if it is ok.
*----------------------------------------------------------------------------
CheckSum:
	move.l	(a3)+,d1
	eor.l	d1,d0
	dbf	d7,CheckSum
	andi.l	#$55555555,d0
	rts

ReadTrack:
	move.w	#$4000,DSKLEN(a6)		; dma off first
	move.l	#MFMBUF,DSKPT(a6)
	move.w	#$4489,DSKSYNC(a6)		; sync word
	move.w	#$7f00,ADKCON(a6)		; clear adkcon
	move.w	#$9500,ADKCON(a6)		; MFM precomp, word sync, fast
	move.w	#$9900,DSKLEN(a6)		; $1900 words, written twice to start the dma
	move.w	#$9900,DSKLEN(a6)
.wait
	move.w	INTREQR(a6),d0
	andi.w	#2,d0
	beq.s	.wait
	move.w	#2,INTREQ(a6)			; clear requests DSKBLK
	move.w	#$4000,DSKLEN(a6)
	rts

WaitReady:
	btst.b	#5,(a4)
	bne.s	WaitReady
	rts

MotorOn:
	bset.b	#3,(a5)
	bclr.b	#7,(a5)
	bclr.b	#3,(a5)
	bsr.s	WaitReady
	rts

MotorOff:
	bset.b	#3,(a5)
	bset.b	#7,(a5)
	bclr.b	#3,(a5)
	rts

Track0:
	bset.b	#1,(a5)				; outwards
.loop
	btst.b	#4,(a4)
	beq.s	.home
	bsr.w	Step
	bsr.w	StepWait
	bra.s	.loop
.home
	clr.w	Track-Loader+LOADER
	rts

*----------------------------------------------------------------------------
* Move the heads to cylinder d0.
*----------------------------------------------------------------------------
Seek:
	bclr.b	#1,(a5)
	move.w	#1,d3
	sub.w	Track(pc),d0
	beq.s	.done				; already there
	bgt.s	.out
	bset.b	#1,(a5)
	neg.w	d3
	neg.w	d0
.out
	subq.w	#1,d0
.step
	bsr.w	Step
	bsr.w	StepWait
	add.w	d3,Track-Loader+LOADER
	dbf	d0,.step
.done
	rts

StepWait:
	move.w	#3000,d7
.loop
	dbf	d7,.loop
	bsr.s	WaitReady
	rts

Step:
	bclr.b	#0,(a5)
	nop					; vila lite
	nop
	nop
	bset.b	#0,(a5)
	rts
Retry:						; våra variabler
	dc.w	$0000
Key:
	dc.l	$00000000
Track:						; -1 = where are the heads ? go home first
	dc.w	$ffff

*============================================================================
* PHA! (en gåva till alla rippers)
*
* If you press reset during the demo and have extra memory the rom jumps here
* via ColdCapture, before it has cleared anything. We fill the memory from
* $41e to the top with "PHA!" so nobody can rip the parts or the music with a
* cartridge or a monitor after a reset, and then let the reset go on.
*============================================================================
MFMBuf:
PhaRutin:
	lea	LOADER.w,a2
	move.l	#$1fef6,d7			; the rest of 512k in long words
.fill
	move.l	#$50484121,(a2)+		; "PHA!"
	subq.l	#1,d7
	bgt.s	.fill
	jmp	(a5)				; a5 = back to the rom
