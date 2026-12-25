#!/usr/bin/env python3
"""Differential test of record_sprite_fast() against record_sprite_1(), both taken from src/custom.cpp.
usage: sprite_test.py <C++ compiler and flags...> [-- <runner...>]     e.g. sprite_test.py arm-linux-gnueabihf-g++ -mfpu=neon-vfpv4 -static -- qemu-arm-static   (Linaro GCC 6.3)
Builds the real code and three mutants; the real one must agree on every case, every mutant must be caught."""
import os, re, subprocess, sys, tempfile
args = sys.argv[1:]; run = []
if '--' in args: i = args.index('--'); args, run = args[:i], args[i + 1:]
here = os.path.dirname(os.path.abspath(__file__)); src = open(here + '/../../../src/custom.cpp').read()
def cut(a, b): i = src.index(a); return src[i:src.index(b, i)]
slow = cut('static void record_sprite_1(int sprxp', '/* One byte of sprite data')
fast = cut('static uae_u16 sprite_expand[256][4];', '/* DATAB contains the sprite data')
main = r'''
int main() {
	for (int i = 0; i < 256; i++) sprite_ab_merge[i] = (((i & 15) ? 1 : 0) | ((i & 240) ? 2 : 0));
	for (int i = 0; i < 16; i++) {
		clxmask[i] = (((i & 1) ? 0xF : 0x3) | ((i & 2) ? 0xF0 : 0x30) | ((i & 4) ? 0xF00 : 0x300) | ((i & 8) ? 0xF000 : 0x3000));
		sprclx[i] = (((i & 0x3) == 0x3 ? 1 : 0) | ((i & 0x5) == 0x5 ? 2 : 0) | ((i & 0x9) == 0x9 ? 4 : 0) | ((i & 0x6) == 0x6 ? 8 : 0) | ((i & 0xA) == 0xA ? 16 : 0) | ((i & 0xC) == 0xC ? 32 : 0)) << 9;
	}
	init_sprite_expand(); std::mt19937 r(1); int fastruns = 0, slowruns = 0, coll = 0;
	for (int n = 0; n < 200000; n++) {
		uae_u16 a[48] = {}, b[48]; const int num = r() % 8, dbl = r() % 2, kind = r() % 4;
		if (kind) for (int k = 0; k < 48; k++) if (r() % (kind * 4) == 0) a[k] = kind == 1 ? 3 << (2 * num) : (uae_u16)(r() & r());
		memcpy(b, a, sizeof a); uae_u32 d = r(); if (r() % 2) d &= r(); if (r() % 3 == 0) d >>= r() % 32; if (r() % 5 == 0) d &= ~0xff00u;
		const uae_u32 mask = r() % 4 ? clxmask[r() % 16] : 0; const int off = r() % 8;
		clxdat = 0; record_sprite_1(100, a + off, d, num, dbl, 0, mask != 0, mask); const uae_u32 ca = clxdat; clxdat = 0; coll += ca != 0;
		if (record_sprite_fast(b + off, d, num, dbl, mask)) { fastruns++; if (ca) { printf("FAIL %d: missed a collision\n", n); return 1; }
			if (memcmp(a, b, sizeof a)) { printf("FAIL %d: num %d dbl %d data %08x\n", n, num, dbl, d); return 1; } }
		else { slowruns++; if (!mask) { printf("FAIL %d: refused without collisions\n", n); return 1; } }
	}
	printf("ok: %d fast, %d left to the slow path, %d with collisions\n", fastruns, slowruns, coll); return fastruns < 50000 || coll < 1000;
}'''
head = '''#include <cstdint>
#include <cstdio>
#include <cstring>
#include <random>
#ifdef __ARM_NEON
#include <arm_neon.h>
#endif
typedef uint16_t uae_u16; typedef uint32_t uae_u32;
static uae_u32 sprite_ab_merge[256], sprclx[16], clxmask[16], clxdat; static int sprite_minx; static bool brdspractive() { return false; }
'''
muts = [('the real code', None, None), ('mutant: wrong shift', 'const int shift = 2 * num;\n\tconst int cells', 'const int shift = 2 * (num & 6);\n\tconst int cells'),
        ('mutant: collisions ignored', 'if (old & collision_mask &', 'if (0 && old & collision_mask &'), ('mutant: old bits not kept', '*buf = (uae_u16)((*buf & keep) | col);', '*buf = (uae_u16)col;')]
bad = 0
with tempfile.TemporaryDirectory() as t:
    for name, a, b in muts:
        f = fast
        if a: assert a in f, name; f = f.replace(a, b)
        open(t + '/t.cpp', 'w').write(head + slow + f + main)
        subprocess.run(args + ['-O3', '-std=c++14', '-o', t + '/t', t + '/t.cpp'], check=True)
        p = subprocess.run(run + [t + '/t'], capture_output=True, text=True); print(f'{name}: {p.stdout.strip()}')
        bad += (p.returncode != 0) != bool(a)
print('sprite test', 'FAILED' if bad else 'passed'); sys.exit(bad)
