# No -ffast-math and no fused multiply: the same picture on every machine.
CC	= gcc
CFLAGS	= -std=c99 -O2 -Wall -Wextra -ffp-contract=off
OBJS	= pv.o trace.o shade.o ham.o

pv: $(OBJS)
	$(CC) -o $@ $(OBJS) -lm

$(OBJS): pv.h

enigma.raw: pv scenes/enigma.pv
	./pv scenes/enigma.pv $@

check: enigma.raw
	python3 compare.py enigma.raw

clean:
	rm -f pv $(OBJS) *.raw *.ppm diff.png

.PHONY: check clean
