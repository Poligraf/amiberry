// SPDX-License-Identifier: GPL-3.0-or-later
// Pandory DX: on a 720p (or bigger) output the picture is scaled by a whole number, nearest-neighbour, aspect correct.
// "Auto" scaling (the default, scaling_method -1) uses this; below 720p (the device's own 640x480) it stays as upstream.
// The picture size passed in is the renderer's logical size, which already has the Amiga's pixel aspect (gfx_correct_aspect).
// SDL 2.0.7's SDL_RenderSetIntegerScale divides integers: a picture larger than the output gives a scale of 0 (black screen),
// so the picture must fit at 1x.
#pragma once
namespace pandory {

inline int IntegerScale(int outW, int outH, int w, int h) {
	if (w <= 0 || h <= 0 || outW <= 0 || outH <= 0)
		return 0;
	const int sx = outW / w, sy = outH / h;
	return sx < sy ? sx : sy;
}
inline bool UseIntegerScale(int outW, int outH, int w, int h) {
	return outH >= 720 && IntegerScale(outW, outH, w, h) >= 1;
}

} // namespace pandory
