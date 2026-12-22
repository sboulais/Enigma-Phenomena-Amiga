*----------------------------------------------------------------------
* buffers.s - empty memory
*----------------------------------------------------------------------
ScrollScr:					; 16 lines * 92 bytes
	ds.w	736
Screen1:					; 3 planes 320*272
	ds.w	16320
Screen2:
	ds.w	16320
Screen3:
	ds.w	16320
MulTab:						; a * b / 128
	ds.w	16448
MulMid:
	ds.w	16320
