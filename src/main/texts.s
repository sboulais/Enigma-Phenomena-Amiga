*----------------------------------------------------------------------
* texts.s - what we have to say
*----------------------------------------------------------------------

*----------------------------------------------------------------------------
* The last part of the demo has its own texts. 0 = new line, 1 = the end.
*----------------------------------------------------------------------------
Text2:
	dc.b	"YES !!!!",$00
	dc.b	" ",$00
	dc.b	"LET THE DEMO BEGIN",$00
	dc.b	"WITH A WEIRD CUBE",$01
Text3:
	dc.b	"AND NOW LADIES",$00
	dc.b	"and ",$00
	dc.b	"GENTLEMEN",$00
	dc.b	" ",$00
	dc.b	"LET'S GO FOR A",$00
	dc.b	"REAL TRIP TO MARS",$01
Text4:
	dc.b	"AND WHILE WE ARE",$00
	dc.b	"AT IT",$00
	dc.b	" ",$00
	dc.b	"HOW ABOUT A",$00
	dc.b	"LIGHTSOURCED WORLD",$01
Text5:
	dc.b	"AND AS ALWAYS....",$00
	dc.b	" ",$00
	dc.b	"SOME RECORDS WILL",$00
	dc.b	"BE BROKEN",$01
Text6:
	dc.b	"WOW!!!! THAT SPHERE",$00
	dc.b	"CONSISTED OF",$00
	dc.b	" ",$00
	dc.b	"800 POINTS",$00
	dc.b	"rotated around all three axiz",$01
Text7:
	dc.b	"COMING UP NEXT IS",$00
	dc.b	" ",$00
	dc.b	"OLLESBOLL",$00
	dc.b	" ",$00
	dc.b	"it consists of 42 polygons",$00
	dc.b	"in four bitplanes",$01
Text8:
	dc.b	"ALL SPHERES WERE",$00
	dc.b	"OF COURSE RUNNING",$00
	dc.b	"IN FULL FRAME-RATE",$00
	dc.b	" ",$00
	dc.b	"but now prepare",$00
	dc.b	"for something really fast",$01
Text9:
	dc.b	"MORE NEW THINGS.....",$00
	dc.b	" ",$00
	dc.b	"lets hear it for",$00
	dc.b	"a",$00
	dc.b	"RAY-TRACED",$00
	dc.b	"FRACTAL !",$01
Text10:
	dc.b	"AND FINALLY LET'S",$00
	dc.b	"DEAL WITH",$00
	dc.b	"SOME",$00
	dc.b	"RUMOURS",$01

*----------------------------------------------------------------------------
* Aldrig använd! The demo ends without it.
*----------------------------------------------------------------------------
TextEnd:
	dc.b	"THE END",$01
