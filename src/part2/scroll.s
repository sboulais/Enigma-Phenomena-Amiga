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
	dc.b	"                                                   WELL HOW "
	dc.b	"ABOUT THAT !!!!!!!      A SHAKY STARFIELD IN A LOUSY BORDER "
	dc.b	"         AIN'T THAT SOMETHING FOLKS !!!!!!"
	dc.b	$01,$06
	dc.b	"                      BUT LET'S APPROACH IT FROM SOME NEW AN"
	dc.b	"GLES                                                        "
	dc.b	"                  YEAHH !!!!!    A HIDDEN LINE VECTOR       "
	dc.b	"                                                            "
	dc.b	"                      AND A PHENOMENA LOGO IN PLANE-VECTOR  "
	dc.b	"                 "
	dc.b	$01,$08
	dc.b	"                      BUT NOW LET'S......         SPIN IT !!"
	dc.b	"!!!"
	dc.b	$01,$01
	dc.b	"    "
	dc.b	$01,$08
	dc.b	"                                                            "
	dc.b	"    "
	dc.b	$01,$06
	dc.b	"HI FELLERS !   THIS IS AZATOTH ON THE KEYS PRESENTING WHAT I"
	dc.b	" WOULD LIKE TO CALL TV-BOX.      YA SEE I GOT THE IDEA TO CO"
	dc.b	"DE IT WHEN I WAS WATCHING THE TELEVISION AND THEY WERE SHOWI"
	dc.b	"NG A COOL CUBE WITH COMING ATTRACTIONS IN IT.               "
	dc.b	" ANYWAY LET'S MOVE IT                                       "
	dc.b	"        "
	dc.b	$01,$06
	dc.b	"                           HHMM MAYBE IT'S GETTING TO ABNORM"
	dc.b	"AL !!!!!!!                 WE BETTER END IT BEFORE IT GOES B"
	dc.b	"ESERK            "
	dc.b	$00
