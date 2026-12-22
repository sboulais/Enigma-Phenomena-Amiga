*----------------------------------------------------------------------
* replay.s - the music player
*----------------------------------------------------------------------

*============================================================================
* The replay. This is the NoisePacker format: the patterns are packed to one
* table of offsets per position and step, and the samples follow the patterns.
* Timing with timer A of CIA B (level 6): the dma is started a few raster
* lines after the vbl, and the loop pointers are written a bit after that. So
* no busy waiting in the interrupt!
*
* InitMusic	once
* PlayMusic	every frame
* StopMusic	aldrig anropad, the reset makes it silent anyway
*============================================================================
InitMusic:
	lea	Musik,a4
	lea	CUSTOM,a5
	lea	PosPtr(pc),a6
	moveq	#2,d0				; three tables: positions, patterns, steps
	moveq	#0,d1
	move.l	a4,a3
.ptr
	add.w	(a4)+,a3
	move.l	a3,(a6)+
	dbf	d0,.ptr
	move.w	(a4)+,d0			; the last size: where the samples begin
	add.l	d0,a3
	move.l	VEC_LEVEL6.w,(a6)+		; save the old level 6 vector
	move.l	#$1060100,(a6)+			; counter 1, speed 6
	move.w	#$8000,(a6)+
	move.l	d1,(a6)+
; jump table for the effects. Written with move.l so the player needs no
; relocation of the variables...
	move.l	#FxPortUp,(a6)+
	move.l	#FxPortDown,(a6)+
	move.l	#FxTonePort,(a6)+
	move.l	#FxVibrato,(a6)+
	move.l	#FxToneVol,(a6)+
	move.l	#FxVibVol,(a6)+
	move.l	#FxVolSlide,(a6)+
	move.l	#FxArpeggio,(a6)+
	move.l	#CmdJump,(a6)+
	move.l	#CmdVolume,(a6)+
	move.l	#CmdBreak,(a6)+
	move.l	#CmdFilter,(a6)+
	move.l	#CmdSpeed,(a6)+
	moveq	#0,d0
	move.l	a4,a6
	add.w	-8(a4),a6			; a6 = end of the sample table
	sub.w	#12,a6

*----------------------------------------------------------------------------
* make real pointers of all samples
*----------------------------------------------------------------------------
.sample
	move.l	a3,(a4)
	move.l	a3,a2
	move.w	sm_loopstart(a4),d0
	add.w	d0,d0
	add.l	d0,a2
	move.l	a2,sm_loopptr(a4)
	move.w	sm_len(a4),d0
	add.w	d0,d0
	add.l	d0,a3
	add.w	#16,a4
	cmp.l	a4,a6
	bne.s	.sample
	bset.b	#1,CIAAPRA			; filter off
	move.w	d1,AUD0VOL(a5)
	move.w	d1,AUD1VOL(a5)
	move.w	d1,AUD2VOL(a5)
	move.w	d1,AUD3VOL(a5)
	move.l	#SetLoops,VEC_LEVEL6.w
	lea	CIABPRA,a0
	tst.b	CIAB_ICR(a0)			; ack
	move.b	#127,CIAB_ICR(a0)		; all cia-b ints off
	move.b	#8,CIAB_CRA(a0)			; one shot
	move.b	d1,CIAB_TALO(a0)		; timer = $0200 e-clocks = 0.7 ms, 11 lines
	move.b	#2,CIAB_TAHI(a0)
	move.b	#$81,CIAB_ICR(a0)		; timer a int on
	rts

*----------------------------------------------------------------------------
* Tysta musiken. Nobody calls this one.
*----------------------------------------------------------------------------
StopMusic:
	moveq	#0,d0
	lea	CUSTOM,a5
	move.w	d0,AUD0VOL(a5)
	move.w	d0,AUD1VOL(a5)
	move.w	d0,AUD2VOL(a5)
	move.w	d0,AUD3VOL(a5)
	bclr.b	#1,CIAAPRA
	move.w	#15,DMACON(a5)
	move.w	#$2000,INTENA(a5)
	move.l	OldLevel6(pc),VEC_LEVEL6.w
	rts

*============================================================================
* Called from the vbl interrupt.
*============================================================================
PlayMusic:
	moveq	#0,d6
	lea	CUSTOM+AUD3LC,a4
	lea	MusVars(pc),a6
	subq.b	#1,(a6)				; count down the speed
	bhi.w	Effects				; only the effects this frame
; new step: get the pointers of the four tracks
	lea	PosPtr(pc),a3
	move.l	(a3)+,a0
	add.w	mt_pos(a6),a0			; position
	move.w	(a0),d0				; pattern number
	move.l	(a3)+,a0
	add.w	d0,a0
	move.l	(a3)+,a1
	add.w	mt_row(a6),a1			; step
	lea	Channels(pc),a2
	moveq	#8,d0				; dma bit of channel 4
	moveq	#0,d5				; dma bits to start

MusChan:
	moveq	#0,d1
	move.w	(a0)+,d1			; offset of this track in the packed data
	lea	0(a1,d1.l),a3
	move.b	(a3)+,d1			; 3 bytes: note*2 + bit 4 of the sample
	move.b	(a3)+,d3			; sample low, command
	move.b	(a3)+,d4			; parameter
	move.b	d3,d7
	lsr.b	#4,d7
	move.b	d1,d2
	andi.w	#1,d2
	beq.s	.low
	moveq	#16,d2				; samples 17-31
.low
	lea	Musik+8-16,a3			; the table begins with sample 1
	or.b	d7,d2
	bne.s	.newsmp				; new sample ?
	move.b	ch_sample(a2),d2		; no, take the last one
	lsl.w	#4,d2
	add.w	d2,a3
	bra.s	.cmd
.newsmp
	move.b	d2,ch_sample(a2)
	lsl.w	#4,d2
	add.w	d2,a3
	move.w	6(a3),ch_volume(a2)		; default volume
.cmd
	andi.w	#$f,d3
	move.b	d3,ch_cmd(a2)
	move.b	d4,ch_param(a2)
	andi.w	#$fe,d1				; note*2
	beq.s	.nonote
	move.w	PeriodTab-2(pc,d1.w),d7		; period
	subq.w	#3,d3				; 3 = tone portamento: no new note
	beq.w	SetTarget
	subq.w	#2,d3				; 5 = tone portamento and volume slide
	beq.w	SetTarget
	or.w	d0,d5				; start the dma of this one
	move.b	d1,(a2)
	move.b	d6,ch_vibpos(a2)
	move.w	d7,ch_period(a2)
	move.l	(a3)+,(a4)			; start and length
	move.w	(a3)+,ac_len(a4)
	addq.w	#2,a3
	move.l	(a3)+,ch_loopptr(a2)		; remember the loop
	move.w	(a3)+,ch_looplen(a2)
	subq.w	#6,d3				; commands from 11 have an own routine
	bmi.s	SetPer
	add.w	d3,d3
	add.w	d3,d3
	move.l	$2a(a6,d3.w),a3
	jmp	(a3)
.nonote
	subi.w	#11,d3
	bmi.s	SetPer
	add.w	d3,d3
	add.w	d3,d3
	move.l	$2a(a6,d3.w),a3
	jmp	(a3)

	include	"main/periods.s"

SetPer:
	move.w	ch_period(a2),ac_per(a4)

SetVol:
	move.w	ch_volume(a2),ac_vol(a4)
	addq.w	#6,a2				; next channel
	sub.w	#16,a4				; channel 4 first, 1 last
	lsr.w	#1,d0
	bne.w	MusChan
	move.w	d5,CUSTOM+DMACON		; stop the dma...
	move.b	d5,mt_dma+1(a6)			; ...and start it again in a while
	move.b	mt_speed(a6),(a6)		; reload the counter
	move.l	#StartDma,VEC_LEVEL6.w		; level 6 -> start the dma
	move.b	#$19,$bfde00			; start timer a, one shot
; next step
	move.l	PosPtr(pc),a0
	bset.b	#0,mt_break(a6)
	beq.s	.newpos
	addq.w	#3,mt_row(a6)			; 3 bytes per step
	cmpi.w	#192,mt_row(a6)			; 64 steps
	bne.s	.exit
.newpos
	move.w	d6,mt_row(a6)
	addq.w	#2,mt_pos(a6)
	move.w	mt_pos(a6),d0
	cmp.w	-4(a0),d0			; last position ?
	bne.s	.exit
	move.w	-2(a0),mt_pos(a6)		; restart position
.exit
	rts

*----------------------------------------------------------------------------
* commands that are done once, on the new step
*----------------------------------------------------------------------------
CmdVolume:
	move.b	d4,ch_volume+1(a2)
	bra.s	SetPer

CmdBreak:
	move.w	d6,mt_break(a6)
	bra.s	SetPer

CmdJump:
	move.w	d6,mt_break(a6)
	move.b	d4,mt_pos+1(a6)
	bra.s	SetPer

CmdSpeed:
	move.b	d4,mt_speed(a6)
	bra.w	SetPer

CmdFilter:
	andi.b	#$fd,CIAAPRA
	or.b	d4,CIAAPRA
	bra.w	SetPer

*----------------------------------------------------------------------------
* note with portamento: only remember where to go
*----------------------------------------------------------------------------
SetTarget:
	move.b	d6,ch_dir(a2)
	move.w	d7,ch_target(a2)
	cmp.w	ch_period(a2),d7
	beq.s	.same
	bge.w	SetVol
	move.b	#1,ch_dir(a2)
	bra.w	SetVol
.same
	move.w	d6,ch_target(a2)
	bra.w	SetVol

*----------------------------------------------------------------------------
* commands that are done on every frame between the steps
*----------------------------------------------------------------------------
Effects:
	lea	Channels(pc),a0
	moveq	#3,d0

FxChan:
	moveq	#0,d1
	move.b	ch_cmd(a0),d1
	beq.s	NextChan
	subq.w	#8,d1
	bhi.s	NextChan
	addq.w	#7,d1
	add.w	d1,d1
	add.w	d1,d1				; command*4
	move.l	$a(a6,d1.w),a3
	jmp	(a3)

NextChan:
	addq.w	#6,a0
	sub.w	#16,a4
	dbf	d0,FxChan
	rts

FxPortUp:
	moveq	#0,d2
	move.b	ch_param(a0),d2
	sub.w	d2,ch_period(a0)
	cmpi.w	#113,ch_period(a0)		; not higher than b-3
	bpl.s	.ok
	move.w	#113,ch_period(a0)
.ok
	move.w	ch_period(a0),ac_per(a4)
	bra.s	NextChan

FxPortDown:
	moveq	#0,d2
	move.b	ch_param(a0),d2
	add.w	d2,ch_period(a0)
	cmpi.w	#$358,ch_period(a0)		; not lower than c-1
	bmi.s	.ok
	move.w	#$358,ch_period(a0)
.ok
	move.w	ch_period(a0),ac_per(a4)
	bra.s	NextChan

*----------------------------------------------------------------------------
* arpeggio
*----------------------------------------------------------------------------
FxArpeggio:
	moveq	#0,d2
	move.b	(a6),d2
	sub.b	mt_speed(a6),d2			; frame in this step
	neg.b	d2
	move.b	ArpTab(pc,d2.w),d2
	beq.s	.base
	subq.b	#2,d2
	beq.s	.second
	move.b	ch_param(a0),d2
	lsr.w	#3,d2
	andi.w	#$e,d2
	bra.s	.add
.second
	move.b	ch_param(a0),d2
	andi.w	#$f,d2
	add.w	d2,d2
.add
	add.b	(a0),d2
	cmp.w	#72,d2
	bls.s	.get
	moveq	#72,d2
.get
	lea	PeriodTab-2(pc),a3
	move.w	0(a3,d2.w),ac_per(a4)
	bra.w	NextChan
.base
	move.w	ch_period(a0),ac_per(a4)
	bra.w	NextChan

	include	"main/fxtab.s"

FxVibrato:
	move.b	ch_param(a0),d3
	beq.s	FxVibVol
	move.b	d3,ch_vibrato(a0)

FxVibVol:
	move.b	ch_vibpos(a0),d3
	lsr.b	#2,d3
	andi.w	#$1f,d3
	moveq	#0,d2
	move.b	VibTab(pc,d3.w),d2
	move.b	ch_vibrato(a0),d3
	andi.w	#$f,d3
	mulu.w	d3,d2
	lsr.w	#7,d2
	move.w	ch_period(a0),d3
	tst.b	ch_vibpos(a0)
	bmi.s	.sub
	add.w	d2,d3
	bra.s	.set
.sub
	sub.w	d2,d3
.set
	move.w	d3,ac_per(a4)
	move.b	ch_vibrato(a0),d3
	lsr.b	#2,d3
	andi.w	#$3c,d3
	add.b	d3,ch_vibpos(a0)		; speed
	cmp.b	#20,d1				; vibrato + volume slide ? ($14 = command*4)
	bne.w	NextChan

FxVolSlide:
	move.b	ch_param(a0),d2
	add.b	d2,ch_volume+1(a0)
	bmi.s	.zero
	cmpi.b	#64,ch_volume+1(a0)
	bmi.s	.set
	move.w	#64,ch_volume(a0)		; max 64
.set
	move.w	ch_volume(a0),ac_vol(a4)
	bra.w	NextChan
.zero
	move.w	d6,ch_volume(a0)
	move.w	ch_volume(a0),ac_vol(a4)
	bra.w	NextChan

FxTonePort:
	move.b	ch_param(a0),d2
	beq.s	FxToneVol
	move.b	d2,ch_slide+1(a0)

FxToneVol:
	move.w	ch_target(a0),d2		; anything to do ?
	beq.s	.vol
	move.w	ch_slide(a0),d3
	tst.b	ch_dir(a0)
	bne.s	.up
	add.w	d3,ch_period(a0)
	cmp.w	ch_period(a0),d2		; framme ?
	bgt.s	.set
	move.w	d2,ch_period(a0)
	move.w	d6,ch_target(a0)
.set
	move.w	ch_period(a0),ac_per(a4)
.vol
	cmp.b	#16,d1				; with volume slide ? ($10 = command*4)
	beq.s	FxVolSlide
	bra.w	NextChan
.up
	sub.w	d3,ch_period(a0)
	cmp.w	ch_period(a0),d2
	blt.s	.set
	move.w	d2,ch_period(a0)
	move.w	d6,ch_target(a0)
	move.w	ch_period(a0),ac_per(a4)
	cmp.b	#16,d1
	beq.w	FxVolSlide
	bra.w	NextChan

*============================================================================
* Level 6 interrupts. First the dma goes on...
*============================================================================
StartDma:
	tst.b	CIABICR				; ack
	move.b	#$19,$bfde00			; one more shot
	move.l	#SetLoops,VEC_LEVEL6.w		; the next one is SetLoops
	move.w	MusDma(pc),CUSTOM+DMACON
	move.w	#$2000,CUSTOM+INTREQ		; clear requests EXTER
	rte

*----------------------------------------------------------------------------
* ...and then the loops of the samples are written, when the hardware has
* fetched the start pointers.
*----------------------------------------------------------------------------
SetLoops:
	tst.b	CIABICR
	movem.l	a5-a6,-(sp)
	lea	Loops(pc),a5
	lea	CUSTOM,a6
	move.l	(a5)+,AUD3LC(a6)
	move.w	(a5)+,AUD3LEN(a6)
	move.l	(a5)+,AUD2LC(a6)
	move.w	(a5)+,AUD2LEN(a6)
	move.l	(a5)+,AUD1LC(a6)
	move.w	(a5)+,AUD1LEN(a6)
	move.l	(a5)+,AUD0LC(a6)
	move.w	(a5)+,AUD0LEN(a6)
	move.w	#$2000,INTREQ(a6)		; clear requests EXTER
	move.l	OldLevel6(pc),VEC_LEVEL6.w	; tillbaka med den gamla
	movem.l	(sp)+,a5-a6
	rte

	include	"main/musvars.s"
