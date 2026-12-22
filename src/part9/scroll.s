*----------------------------------------------------------------------
* scroll.s - variables and text of the scroller
*----------------------------------------------------------------------
Speed:
	dc.w	$0000
NewSpeed:
	dc.w	$0004
ScrollX:					; 0-367
	dc.w	$0000
OldX:
	dc.w	$0000
TextPtr:
	dc.l	ScrollText
ScrollText:
	dc.b	"        SO PREPARE YOURSELF FOR A RAYTRACED FRACTAL.....    "
	dc.b	"    "
	dc.b	$01,$08
	dc.b	"                           "
	dc.b	$01,$01
	dc.b	"      "
	dc.b	$01,$08
	dc.b	"             "
	dc.b	$01,$04
	dc.b	"               YEAHH !!!!    LOOK AT THIS BEAUTY !!!!!    AL"
	dc.b	"L CALCULATED BY MY OWN RAYTRACER CALLED PERFECT VIEW.    IT'"
	dc.b	"S DEVELOPED IN TWO LANGUAGES....   BOTH IN PORTABLE C-CODE B"
	dc.b	"Y ME AND MY FRIEND PETER AND ALSO THE SAME PROGRAM IS REMADE"
	dc.b	" BY ME IN FAST ASSEMBLER CODE.          WE'RE PROBABLY GONNA"
	dc.b	" PORT THE C-VERSION OVER TO A TRUE COLOR SYSTEM LATER ON.   "
	dc.b	"        ANYWAY SO FAR THE TRACER SUPPORTS:   SHADOWS, REFLEC"
	dc.b	"TION, REFRACTION, PHONG-SHADING, UNLIMITED NUMBER OF LIGHTSO"
	dc.b	"URCES, UNLIMITED NUMBER OF PRIMITIVES, RECURSIVE RAY-TREE RO"
	dc.b	"UTINES, TEXTURE-MAPPING, OVERSCAN AND MUCH MORE.     IN FUTU"
	dc.b	"RE VERSIONS CSG, PENUMBRAS, BUMP-MAPPING AND OTHER THINGS WI"
	dc.b	"LL PROBABLY BE ADDED.             MESSAGES FROM ME AZATOTH G"
	dc.b	"OES OUT TO:   FIREFOX - KEEP THE BEST MUSIC UP    TIP - THAN"
	dc.b	"KS FOR YOUR HARD WORK ON THIS GREAT TUNE    MR.GURK - COOL F"
	dc.b	"RACTALS MAN !!!    CELEBRANDIL - HOW IS IT GOING WITH YOUR N"
	dc.b	"EW DEMO ?    DAN - I'LL SEND YOU A PREVIEW OF MY NEXT DEMO I"
	dc.b	"NSTEAD    UNO - THANKS FOR THE GFX !!!!    PHOTON - GET YOUR"
	dc.b	" HANDS ON RAYTRACING BEFORE YOU TALK ABOUT FORMULAS....    Y"
	dc.b	"OU CAN GIVE CREDITS TO THE OLD GREEKS FOR ALL THE MATHS YOUR"
	dc.b	" USING.                                                     "
	dc.b	"                                                            "
	dc.b	"                                         "
	dc.b	$00
