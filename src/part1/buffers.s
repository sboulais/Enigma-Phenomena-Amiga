*----------------------------------------------------------------------
* buffers.s - empty memory, not saved to the disk
*----------------------------------------------------------------------
YTab:						; y * 44
	ds.w	272
Stars:						; 120 * x,y,z
	ds.w	360
Screen1:					; 4 planes 352*272
	ds.w	17952
TextPlane:					; plane 4 of the first screen
	ds.w	5984
Screen2:					; the fourth plane is never used
	ds.w	23936
Screen3:
	ds.w	23936
MulTab:						; a * b / 128
	ds.w	16448
MulMid:						; a = 0, b = 0
	ds.w	16320
