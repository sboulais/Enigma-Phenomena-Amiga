# Enigma, by Phenomena: reconstructed source code

*Enigma* is an Amiga demo by **Phenomena**: code, mathematics and design by **Azatoth**, music by
**Firefox and Tip**, graphics by **Uno**. This is the complete 68000 source of the disk. It
assembles with vasm in Devpac mode, and the disk image that comes out is **byte-identical to the
original**:

```
$ python3 build.py
build/PHENOMENA-Enigma.adf: 901120 bytes, sha1 0e3e1d181a39071411218968fa5a1f12b16f01e5
identical to PHENOMENA-Enigma.adf
```

You need Python 3 and `vasmm68k_mot`. `build.py` never reads the original while it builds. It only
compares at the end, if the file is there.

> **What is original and what is not.** The instructions, data, texts, and all addresses are
> Azatoth's. The labels and comments are **not**: no source was on the disk, so they were
> written for this reconstruction, in the mix of English and Swedish a Swedish coder could have used.
> When a comment says "I", that is a pastiche, not a quote. Where this README guesses at a reason, it says so.

## Contents

1. [Files](#files)
2. [How the demo works](#how-the-demo-works)
3. [The parts and their tricks](#the-parts-and-their-tricks)
4. [Strange things and bugs](#strange-things-and-bugs)
5. [Hidden and dead routines](#hidden-and-dead-routines)
6. [Things left on the disk](#things-left-on-the-disk)
7. [Notes on the build](#notes-on-the-build)

## Files

| Path | Content |
|---|---|
| `build.py` | assembles everything, scrambles it, lays out the disk, compares |
| `src/boot.s` | boot block and track loader |
| `src/loadpic.s` | the first picture, which loads the main program |
| `src/main.s` | main program: music, texts between the parts, loading |
| `src/Part1.s` … `Part10.s` | the ten parts, in the order you see them |
| `src/Part10_old.s` | an older part 10, hidden on the disk as a DOS file |
| `src/saver.s` | the track saver, forgotten behind the boot block |
| `src/<part>/` | what belongs to one program: `copper.s`, `texts.s`, `sintab.s`, `objects.s`, `vars.s`… |
| `src/hardware.i` | names of the hardware registers |
| `src/gfx/`, `src/music/` | raw bitplanes (size and planes are in the names) and the music module |
| `disk/deleted_files.bin` | sectors of deleted files, not part of the demo |

Some labels you will meet everywhere:

| Label | Meaning | Label | Meaning |
|---|---|---|---|
| `BytSkarm` | swap screens | `Visas` | the screen being shown |
| `RensaSkarm` | clear the screen | `Rensas` | the screen being cleared |
| `RitaObjekt` | draw an object | `Ritas` | the screen being drawn |
| `FyllYta` | fill a surface | `Vinklar` | angles |
| `SkrivText` | write a text | `Resan` | the trip |

The sources are in Latin-1 (`å ä ö`), like on the Amiga.

## How the demo works

### Start

1. **Boot block.** It enters supervisor mode with `trap #0`, puts the loader at `$41e`, and loads
   the first picture. The loader's return address on the stack is the address of the picture code,
   so its `rts` starts it.
2. **`loadpic.s`** shows the picture while it loads the main program.
3. **`main.s`** stays at `$3b00` and never leaves. For each part it writes a text, loads the part to
   `$35500`, calls it with `jsr`, and gets control back with `rts`.

There is no operating system after the first instructions, and no file system: everything is read as
whole tracks.

### Memory

| Address | Content |
|---|---|
| `$400` | the reset routine (only on machines with extra memory) |
| `$41e` | track loader, followed by its MFM buffer |
| `$3a50` | stack, growing down; a small copperlist sits on top of it |
| `$3b00` | main program, font, text screen, music (162,508 bytes) |
| `$35500`–`$7ffff` | the running part with its screens and tables |

### Loader

It takes a cylinder, a number of tracks, and a key. It reads with the disk DMA and the `$4489` sync,
decodes the MFM with the processor, and XORs each longword with the key **in the same loop**. There
are two keys: `$94637281` for the picture and main program, `$72122802` for the parts.

### Interrupts

The VBL interrupt plays the music and looks at the left mouse button. A click means "next part", and
the interrupt then does something drastic: it restores the status register, throws the whole stack
away, and **jumps** to the next part instead of returning. The part that was running knows nothing
about it. The button is locked while loading and for a moment after each click.

The music uses timer A of CIA-B to start the sample DMA and set the loop pointers a few raster lines
later. The usual players of the time burned that time in a busy loop. The module looks like the NoisePacker
format: three bytes per note, and patterns stored once and reused.

### Disk

| Cylinders | Content |
|---|---|
| 0 (side 0) | boot block, then the forgotten track saver |
| 1–2 | first picture |
| 3–19 | main program and music |
| 21–24 | part 1 |
| 25–26 | part 3 |
| 27 | part 7 |
| 28–29 | part 2 |
| 30 | part 6 |
| 31–32 | part 4 |
| 33 | part 5 |
| 34–36 | part 8 |
| 37–40 | a small AmigaDOS area with a hidden file |
| 41–67 | part 9 |
| 68–70 | part 10 |
| 71–79 | sectors of deleted files |

## The parts and their tricks

### Multiplication without `muls`

This one carries half the demo. A 64 KB table holds `a*b/128` for all signed bytes. The coordinate
is kept multiplied by 256, and the matrix element is the **displacement** of the instruction:

```
	move.b	d8(a3,d0.w),d3		; d3 = x * matrix element
	add.b	d8(a3,d1.w),d3		; + y * matrix element
	add.b	d8(a3,d2.w),d3		; + z * matrix element
```

Each product costs 14 cycles instead of up to 70. For each frame the program writes the nine matrix
elements into the code. This is used in parts 1, 2, 5, 6 and 7. Where precision matters, as for the edges of the
cube in part 2, the slower and exact `muls` with a 15-bit sine table is used.

### Part 1: stars and credits

120 stars in three planes. The movement is a **script**: a list with "for *n* frames, this speed, this
rotation". Three screens rotate, so the blitter clears one while the processor draws another. For
the end, the star routine exists a second time, with one difference: a star that passes you stays dead.

### Part 2: the TV-BOX

A cube with something running on each of its six sides: two starfields, two hidden-line pyramids,
"21", and the PHA logo. Azatoth's scroller says the idea came from a cube on television.

- A side is only calculated when it is visible, so never more than three at once.
- The pyramids are flattened to 2D first, and that picture is then turned with the cube.
- Only the box around the old cube is cleared, not the screen.
- **The scroller** writes one letter every 16 pixels and moves nothing. Each letter is stored on
  two consecutive lines of a circular buffer, so reading past the right edge gives the
  same line again. The rest is a scroll register and a bitplane pointer.

### Part 3: the "trip to Mars"

A ride through a Swedish landscape: roads, zebra crossings, road signs, a flag, a windmill, a
helicopter that takes off, and a man on a flying carpet. The camera path is not data. It is code, step by step (`Resan`).

- **All roads cost one fill.** The edges are drawn as XOR lines in one plane, and the blitter fills the
  whole ground at once, however many roads there are.
- Where a road leaves the right side of the screen, a line would be needed along the edge. Instead a
  table notes these scanlines, and the processor sets one pixel in each.
- The ground gets darker with distance in the **copperlist**, and is only recalculated when the
  height of the camera changes.
- Polygons are drawn in a separate buffer much larger than the screen, so edges need no clipping.
  Only the visible rectangle is copied.
- 20 objects, surfaces, lines and balls are sorted by distance with bubble sorts.

### Part 4: the lightsourced world

The same engine with an endless chessboard and real light.

- **The board never moves more than one square.** Then it jumps back, and a second list of lines is used,
  in which black and white have changed places.
- The light comes from a lamp just above and in front of the viewer. For each surface the program computes
  the normal, the direction to the lamp, and the cosine between them, then darkens it by distance.
- Vector lengths need square roots. `Langd` starts from the highest bit and does two Newton steps.
- The colour is written into the surface data itself, so the fill routine needs no change.

### Part 5: 800 points

The table multiplication, unrolled four times. The depth is calculated **first**: if a point is on the back
of the sphere, the program skips the rest. The bounce is a half sine that is always read as positive.

### Part 6: the line sphere

98 points and 182 lines. Lines at the front go to one plane and lines at the back to another, so the
darker back side costs nothing.

### Part 7: Ollesboll

42 polygons in four bitplanes, and probably the most elegant idea on the disk. The polygons are not drawn
one by one:

1. Each of the 100 lines has a colour word, initially 0.
2. Each visible surface XORs its colour into all its lines.
3. Each line is drawn once, only in the planes where its colour word has a 1. Those are the planes
   where its two neighbours **differ**.
4. A single blit fills all four planes.

Visibility and shading both come from one number, the average depth of the surface. This works
because the object is a ball centred on the origin.

### Part 8: the Star Wars scroller

Up to 60 vector letters in perspective in a single plane, with no multiplication or division per point.

- Two tables: one gives the screen line and depth for each position along the tilted plane, the
  other gives `x*200/z` for 80 values of *x* and 300 of *z*.
- At the start the font's coordinates are converted into **offsets in these tables**. Drawing a point is then two table reads.
- Scrolling adds 4 to a pointer.
- Horizontal lines are left out of the font, because the blitter fill does not need them.
- The clear runs during the calculation, and the drawing starts when both are done.

### Part 9: the raytraced fractal

Eight HAM pictures of 320×150, 288,000 bytes, one per frame. They come from Azatoth's own
raytracer, *Perfect View*, according to the scroller. The entry and exit bounces only change bitplane pointers and a
copper wait.

### Part 10: the messages

Hires, 672 pixels wide, with 270 stars that use no bitplane: three hardware sprites are each reused 90
times down the screen.

- Moving all of them means adding 1, 2 or 3 to one byte per star. Overflow wraps them around the screen.
- This part puts its own routine in front of the main program's VBL interrupt, by writing the old vector
  into the operand of a `jmp`.
- The stars pass **in front of** the text while it is dark and **behind** it once it is half bright.
  One priority register is switched in the middle of the fade.

## Strange things and bugs

- **"PHA!"** On a machine with extra memory, the boot block installs a routine in `ColdCapture`
  and repairs the checksum of exec. After a reset the ROM calls it, and it fills chip memory with
  `PHA!`. The likely purpose is to stop rippers from taking the music and code after a reset.
- **A greeting for the curious.** The boot block has a text for whoever inspects it: "Why da fuck
  are ya looking at my boot for". It then invites them to write.
- **Read errors are ignored.** After five failed tries the loader continues with whatever it has.
- **The wrong object moves** (part 3). In the ride of the carpet and of the helicopter, one line
  still changes the position of the *plane*. It was copied from the plane's code and not adapted.
- **One wrong register** (part 4). The loop over the lines of an object does `addq.l #2,a3` where it needs
  `a1`. The colour of a line is then read as an extra line, and later depths come from the wrong
  place. It stays invisible because objects with lines are never sorted, and the extra line is one black dot.
- **Clearing from address 0** (part 7). For the first two frames the address to clear is still 0, and the
  blitter runs backwards. It clears about 20 KB below address 0, which should wrap to the end of chip memory.
- **Work for nothing** (part 7). Before the points of the ball exist, a loop multiplies the empty table by 256.
- **A missing word** (part 8). The colon in the vector font is one word too short, and the next table
  overlaps it. The text contains no colon.
- **A useless queue step** (part 2). In the queue of clear boxes every second move has no effect, and the last one
  reads a word from the next table.
- **A clear that is too short** (part 4). The initial clear covers one screen of two. The other is cleared
  before it becomes visible.
- **The random numbers** start from a seed added to a register that nobody has set. In part 2 the seed is the disk key.
- **26 degrees** (part 6). 14 points × 26° is 364°, so the sphere's meridians are not quite evenly spaced.
- **The reset at the end** relies on the processor's prefetch: `reset` switches the ROM back in at address 0, and
  the `jmp` after it has already been fetched.
- **A signature in the logo.** Under the Phenomena logo of part 8, in very dark blue, is the word `IMBECILLE`.

## Hidden and dead routines

Nothing calls these. They are all in the sources, marked as unused.

| Where | Routine | What it does |
|---|---|---|
| part 3 | `JoyFlyg` | **fly freely with the joystick**; the right mouse button changes the height |
| part 4 | `JoyFlyg` | the same for the lightsourced world, with fire to change speed |
| parts 1, 2 | `Joystick` | only the joystick reader is left |
| parts 3, 4 | `RitaVriden` | draws an object turned around its own axes. Every object still has three words for the angles |
| part 4 | `StillBild` | draws a frame without moving |
| part 3 | `Fade`, `FadaTill`, `FadaFult`, `WaitFrames`, `WaitVBL` | general routines; `FadaFult` is a cruder fade that counts through colour values |
| part 6 | `RensaSkarm` | full clear, replaced by the box clear |
| parts 8, 9, 10 | `FadaTill` | fade from any colours to any others |
| main | `StopMusic` | the final reset silences the music anyway |

The two `JoyFlyg` routines were probably used to try out the camera paths. To use one, you would
have to call it in the frame loop.

**Forgotten data**

- `TextEnd` in the main program: the demo has a "**THE END**" that is never shown.
- `Zebra2` in part 3: a second zebra crossing, complete, but missing from the object list.
- `graphics.library`, with room for the library base and old copperlist, in parts 1, 3, 9 and 10. None of
  them opens a library.
- Two palette words after the main font, probably from the program that saved the picture.
- Copper entries for bitplanes that are not used: the first picture prepares five and uses four.

## Things left on the disk

These were never meant to be seen. `build.py` regenerates all of them except the deleted files.

- **A track saver** (`src/saver.s`), on track 0 right after the boot block. It encodes MFM with the blitter and
  writes tracks directly. Azatoth most likely mastered the disk with it. The boot track was written
  from a memory area holding the saver itself **and its MFM buffer**. So the rest of
  the track contains the MFM encoding of its own first sectors, and `build.py` recomputes it exactly.
- **A hidden file**, `Part10.$35500`, on a volume named `Enigma-Azatoth-1991` and dated 2 December 1990.
  It is an older part 10 (`src/Part10_old.s`) with nine pages instead of fourteen, one fixed duration for
  all pages, the name of the BBS, *Paranoia*, and a different letter K. The five later pages welcome
  Karon, invite you to the Phenomena and Razor 1911 party, credit Terminator for the font, and give a contact address.
- **Unused bytes of DOS buffers.** The last block of that file and the bitmap block end with data from
  earlier blocks of the same file.
- **An older part 5** on cylinder 32, before it moved to 33. Seven copper waits differ.
- **An older part 9** on cylinder 37. Only its first 82 sectors were scrambled.
- **Deleted files** on cylinders 71–79, 198 sectors:

| Header block | Fragment |
|---|---|
| 990 | older part 8. Its text ends with "AND IF YOURE A NICE GUY MAYBE I WILL WRITE BACK TO YOU" |
| 1012 | the logo of part 8 |
| 1000 | the font of the main program |
| 998 | HAM picture, 352 pixels wide: a red ball and a black mirror ball with their shadows on a blue plane, apparently a raytracer test. The mirror ball looks blue because it reflects the plane. The last 90 lines are left |
| 995 | the same picture as 998, saved one bitplane after the other: the end of plane 1 and the start of plane 2. It has the 22 top lines that are missing in 998, but only in this one plane |
| 992 | packed picture, 320 pixels wide in 32 colours: a "MUSIC" logo between two neon tubes, with a handwritten neon word that looks like "erne". The drawing is complete, but the palette is lost. The stripes of the letters stop at the C, so it was probably unfinished |
| 974 | **unfinished ENIGMA logo** of part 1, packed: the last 58 lines (see below) |
| 1014 | the same unfinished logo as raw data: lines 13–84 of the first bitplane |
| 937 | not identified |

**The unfinished ENIGMA logo.** Files 974 and 1014 share nine lines, and these are identical to the pixel.
Together they show the first bitplane of the logo from line 13 to the bottom.

- The left side already has its neon reflections and light rays. The other letters only have
  white outlines and a flat fill.
- It has two signatures: `HYBRIS-MICKE` on the left and `-UNO-` on the right. In the final logo the first one is
  gone, and the second one has become `UNO SCX`.
- The palette was in the lost part of the file. With the palette of the final logo the shades fall into
  place, and `HYBRIS-MICKE` is then almost black on black.
- File 974 ends with a few lines of yet another version, which already has the longer signature on the right and
  the text on the left moved to the right.

One of these sectors (1606) has a single wrong bit in its sequence number, so its DOS checksum fails.

## Notes on the build

- Command used: `vasmm68k_mot -quiet -Fbin -devpac`. Tested with vasm 2.0g.
- The parts end with their screens and tables as `ds` buffers. These are not on the disk, so
  `build.py` checks that everything past the last track is zero and cuts it off.
- Text, tables and copperlists can be edited freely as long as the program fits in its tracks. If you
  change the boot block, correct its checksum too; `build.py` checks it.
- `disk/deleted_files.bin` is the only part of the disk kept as raw sectors.
- The original disk contains a postal address and a phone number from 1991, and so do the text files. They are
  required for an identical disk, but should be considered long out of date.
