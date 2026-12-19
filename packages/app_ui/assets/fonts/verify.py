"""Checks that a packaged font draws what its original draws.

Usage: verify.py ORIGINAL PACKAGED AXIS=VALUE[,VALUE...] ... [-- PINNED=VALUE ...]

Every character of the packaged file is drawn at every combination of the
values given, from the original and from the packaged file, and the outlines
and the advance widths are compared. Limiting an axis rounds the outlines
again, so they may differ by a fraction of a unit: the check fails over
0.3 % of the em, which is a twentieth of a pixel in a text of 16 px.
"""
import itertools
import sys

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer


def outlines(font, chars):
    glyphs, cmap, hmtx = font.getGlyphSet(), font.getBestCmap(), font['hmtx']
    drawn = {}
    for char in chars:
        pen = DecomposingRecordingPen(glyphs)
        glyphs[cmap[char]].draw(pen)
        drawn[char] = (pen.value, hmtx[cmap[char]][0])
    return drawn


def numbers(value):
    return [x for _, points in value for point in points for x in point]


def main(original, packaged, *rest):
    split = rest.index('--') if '--' in rest else len(rest)
    axes = {a.split('=')[0]: [float(v) for v in a.split('=')[1].split(',')] for a in rest[:split]}
    pinned = {a.split('=')[0]: float(a.split('=')[1]) for a in rest[split + 1:]}
    chars = sorted(TTFont(packaged).getBestCmap())
    em = TTFont(original)['head'].unitsPerEm
    worst = advance = compared = 0
    for values in itertools.product(*axes.values()):
        place = dict(zip(axes, values))
        a = outlines(instancer.instantiateVariableFont(TTFont(original), {**pinned, **place}), chars)
        b = outlines(instancer.instantiateVariableFont(TTFont(packaged), place), chars)
        for char in chars:
            (shape_a, width_a), (shape_b, width_b) = a[char], b[char]
            assert [op for op, _ in shape_a] == [op for op, _ in shape_b], (place, hex(char))
            worst = max([worst] + [abs(x - y) for x, y in zip(numbers(shape_a), numbers(shape_b))])
            advance = max(advance, abs(width_a - width_b))
            compared += 1
    print(f'{packaged}: {len(chars)} characters at {compared // len(chars)} places, '
          f'largest outline difference {worst:.2f} of {em} units, '
          f'largest advance difference {advance} units')
    return 0 if worst <= em * 0.003 and advance == 0 else 1


if __name__ == '__main__':
    sys.exit(main(*sys.argv[1:]))
