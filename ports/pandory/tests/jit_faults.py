#!/usr/bin/env python3
"""Writes two bootable Amiga disks that make the JIT do what real programs rarely do. Usage: jit_faults.py <folder>
  fpu.adf    double, extended and single precision FPU moves at addresses that are even but not a multiple of 4.
             The background flips between two greens; red = a wrong value.
  probe.adf  a translated loop that reads RAM and then an address with nothing behind it (what an A4000 Kickstart does to size its memory).
             Blue = survived; if the emulator lost its SIGSEGV handler, it dies.
Run with an A1200 Kickstart 3.1, 68040 + FPU, JIT on, 32-bit addresses. On the box compare "User faults" in /proc/cpu/alignment before and after:
fpu.adf must add (almost) none."""
import struct, sys
class Asm:
    def __init__(s): s.w = []; s.lab = {}; s.fix = []
    def __call__(s, *w): s.w += [x & 0xffff for x in w]
    def l(s, n): s.lab[n] = len(s.w)
    def br(s, op, n): s.w += [op, 0]; s.fix.append((len(s.w) - 1, n))         # Bcc.W / BRA.W / DBcc
    def code(s):
        for i, n in s.fix: s.w[i] = ((s.lab[n] - i) * 2) & 0xffff
        return struct.pack('>%dH' % len(s.w), *s.w)
def start():
    a = Asm()
    a(0x7001, 0x7201, 0x4eae, -648)                 # exec CacheControl(EnableI, EnableI): the JIT translates only with the cache on
    a(0x33fc, 0x7fff, 0x00df, 0xf09a, 0x33fc, 0x7fff, 0x00df, 0xf096)  # interrupts and DMA off: the machine is ours
    a(0x41f9, 0x0006, 0x0000)                       # lea $60000,a0
    return a
def fpu():
    a = start()
    a(0x217c, 0x3ff8, 0x0000, 2, 0x42a8, 6)         # move.l #$3ff80000,2(a0); clr.l 6(a0): 1.5
    a(0x383c, 0x0080)                               # move.w #$080,d4
    a.l('outer'); a(0x33c4, 0x00df, 0xf180, 0x0a44, 0x0040, 0x3a3c, 4999)   # colour; flip; move.w #4999,d5
    a.l('loop')
    a(0xf228, 0x5400, 2, 0xf228, 0x7400, 18)        # fmove.d 2(a0),fp0; fmove.d fp0,18(a0)
    a(0xf228, 0x6800, 34, 0xf228, 0x4880, 34, 0xf228, 0x7480, 50)   # fmove.x fp0,34(a0); fmove.x 34(a0),fp1; fmove.d fp1,50(a0)
    for o in (18, 50): a(0x2028, o, 0xb0a8, 2); a.br(0x6600, 'bad'); a(0x2028, o + 4, 0xb0a8, 6); a.br(0x6600, 'bad')
    for pad in (0, 1):                              # fmove.s #1.5,fp2 with its constant at both alignments; fmove.d fp2,66(a0)
        a(*[0x4e71] * pad, 0xf23c, 0x4500, 0x3fc0, 0x0000, 0xf228, 0x7500, 66, 0x0ca8, 0x3ff8, 0x0000, 66); a.br(0x6600, 'bad')
    a(0x52a8, 6)                                    # addq.l #1,6(a0): another value next time
    a.br(0x51cd, 'loop'); a.br(0x6000, 'outer')     # dbra d5,loop
    a.l('bad'); a(0x33fc, 0x0f00, 0x00df, 0xf180); a.l('stop'); a.br(0x6000, 'stop')
    return a.code()
def probe():
    a = start()
    a(0x3a3c, 29999)                                # d5
    a.l('loop'); a(0x2010, 0xd680)                  # move.l (a0),d0; add.l d0,d3
    a.br(0x51cd, 'loop')
    a(0x4a44); a.br(0x6600, 'done')                 # d4 set: that was the second round
    a(0x7801, 0x41f9, 0x0700, 0x0000, 0x3a3c, 9); a.br(0x6000, 'loop')   # lea $07000000,a0 (motherboard RAM of an A4000, not fitted)
    a.l('done'); a(0x33fc, 0x000f, 0x00df, 0xf180); a.l('stop'); a.br(0x6000, 'stop')
    return a.code()
for name, code in (('fpu', fpu()), ('probe', probe())):
    b = bytearray(b'DOS\0' + bytes(4) + struct.pack('>I', 880) + code); b += bytes(1024 - len(b)); c = 0
    for x in struct.unpack('>256I', b): c += x; c = (c & 0xffffffff) + (c >> 32)
    b[4:8] = struct.pack('>I', ~c & 0xffffffff)
    open(f'{sys.argv[1]}/{name}.adf', 'wb').write(b + bytes(901120 - 1024))
