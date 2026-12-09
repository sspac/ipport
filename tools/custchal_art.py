# -*- coding: utf-8 -*-
"""The note on the CHALLENGES sheet that opens the custom challenges: port_custchal.png / .anm2.

The iOS sheet (challengemenu.anm2) has the PC's note - a paper, the key TAB and the words
"PRESS TAB FOR CUSTOM CHALLENGES" - on layers 26..28, and the game hides them (0x5db14c..0x5db170).
On a phone there is no TAB, so the port draws its own note (custchal.c): the PC's paper, and the words
"TAP HERE FOR / custom challenges" put together from two lines the game's own sheet already holds,
the first line of its "TAP HERE FOR DAILY CHALLENGE" and the second line of "PRESS ... FOR custom
challenges" - same hand, same ink, and no new lettering.

Reads work/port-edit/.../seedwidget.png (English). Writes assets/port_custchal.png and .anm2 and prints
the paper's opaque box in the sprite's own grid, which custchal.c takes its tap box from.
Usage: py -3 tools/custchal_art.py
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'work', 'port-edit', 'repentance-resources', 'data', 'gfx', 'ui', 'main menu', 'seedwidget.png')
OUT = os.path.join(ROOT, 'port', 'app', 'src', 'main', 'assets')

TAP = (140, 255, 265, 335)            # "TAP HERE FOR / DAILY CHALLENGE"
CUSTOM = (137, 180, 263, 246)         # "PRESS    FOR / CUSTOM CHALLENGES"
SHIFT = 80                            # the two blocks' "FOR" stand 80 rows apart


def parts(img, box):
    x0, y0, x1, y1 = box
    a = img[y0:y1, x0:x1, 3] > 0
    lab, n = ndimage.label(a, structure=np.ones((3, 3)))
    cs = []
    for i in range(1, n + 1):
        ys, xs = np.nonzero(lab == i)
        cs.append((i, xs.mean() + x0, ys.mean() + y0))
    return lab, cs


def main():
    sheet = Image.open(SRC).convert('RGBA')
    px = np.array(sheet)
    out = np.zeros((176, 160, 4), np.uint8)
    out[0:93, 0:156] = px[0:93, 0:156]                       # the paper

    # line one of the daily words: the labels whose centre is on the upper line
    lab, cs = parts(px, TAP)
    line1 = [i for i, x, y in cs if y < 293 and not (y > 290 and x < 200)]
    # the upper line runs from (156,271) to (244,292); the lower from (156,297) to (240,316)
    line1 = [i for i, x, y in cs if y <= 0.24 * (x - 156) + 271 + 7]
    # line two of the custom words
    lab2, cs2 = parts(px, CUSTOM)
    line2 = [i for i, x, y in cs2 if y >= 0.20 * (x - 161) + 216 - 8]

    dst_x, dst_y = 6 - (145 - 0), 105 - 266                  # the daily block's corner -> (6, 105) in the sheet
    for i in line1:
        ys, xs = np.nonzero(lab == i)
        out[ys + TAP[1] + dst_y, xs + TAP[0] + dst_x] = px[ys + TAP[1], xs + TAP[0]]
    for i in line2:
        ys, xs = np.nonzero(lab2 == i)
        out[ys + CUSTOM[1] + SHIFT + dst_y, xs + CUSTOM[0] + dst_x] = px[ys + CUSTOM[1], xs + CUSTOM[0]]
    Image.fromarray(out).save(os.path.join(OUT, 'port_custchal.png'), optimize=True)

    ys, xs = np.nonzero(out[0:93, 0:156, 3] > 0)
    print('paper box in the sheet: x %d..%d y %d..%d' % (xs.min(), xs.max(), ys.min(), ys.max()))
    ys, xs = np.nonzero(out[96:176, :, 3] > 0)
    print('words box in the sheet: x %d..%d y %d..%d' % (xs.min(), xs.max(), 96 + ys.min(), 96 + ys.max()))
    anm2 = '''<AnimatedActor>
	<Info CreatedBy="Isaac Android port" CreatedOn="09/12/2026" Version="2" Fps="30"/>
	<Content>
		<Spritesheets>
			<Spritesheet Path="port_custchal.png" Id="0"/>
		</Spritesheets>
		<Layers>
			<Layer Name="Paper" Id="0" SpritesheetId="0"/>
			<Layer Name="Words" Id="1" SpritesheetId="0"/>
		</Layers>
		<Nulls/>
		<Events/>
	</Content>
	<Animations DefaultAnimation="Note">
		<Animation Name="Note" FrameNum="1" Loop="false">
			<RootAnimation>
				<Frame XPosition="0" YPosition="0" XScale="100" YScale="100" Delay="1" Visible="true" RedTint="255" GreenTint="255" BlueTint="255" AlphaTint="255" RedOffset="0" GreenOffset="0" BlueOffset="0" Rotation="0" Interpolated="false"/>
			</RootAnimation>
			<LayerAnimations>
				<LayerAnimation LayerId="0" Visible="true">
					<Frame XPosition="15" YPosition="20" XPivot="16" YPivot="16" XCrop="0" YCrop="0" Width="156" Height="93" XScale="100" YScale="100" Delay="1" Visible="true" RedTint="255" GreenTint="255" BlueTint="255" AlphaTint="255" RedOffset="0" GreenOffset="0" BlueOffset="0" Rotation="0" Interpolated="false"/>
				</LayerAnimation>
				<LayerAnimation LayerId="1" Visible="true">
					<Frame XPosition="21" YPosition="24" XPivot="16" YPivot="16" XCrop="0" YCrop="96" Width="126" Height="66" XScale="100" YScale="100" Delay="1" Visible="true" RedTint="255" GreenTint="255" BlueTint="255" AlphaTint="255" RedOffset="0" GreenOffset="0" BlueOffset="0" Rotation="0" Interpolated="false"/>
				</LayerAnimation>
			</LayerAnimations>
			<NullAnimations/>
			<Triggers/>
		</Animation>
	</Animations>
</AnimatedActor>
'''
    open(os.path.join(OUT, 'port_custchal.anm2'), 'w', newline='').write(anm2)


if __name__ == '__main__':
    main()
