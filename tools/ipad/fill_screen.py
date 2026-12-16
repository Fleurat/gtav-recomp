"""Patch the iPad app's letterbox calculation (renderer.cpp, v0.5.0 iOS binary) to fill the screen.

Usage: fill_screen.py <gtav binary> fit43|stretch|zoom
  fit43:   fill the width at 4:3 (with video_mode 1024x770); this is the one resign_install.sh uses.
  stretch: the whole 16:9 picture is stretched to the screen (nothing cut off).
  zoom:    the picture keeps its shape, fills the height, and the sides are cut off.
Refuses to touch a binary whose instructions are not exactly the expected ones.
"""
import struct
import sys

path, mode = sys.argv[1], sys.argv[2]
AT = 0x4B5C0  # file offset = address 0x10004b5c0 (__TEXT starts at file offset 0)


def b_to(src, dst):
    return 0x14000000 | (((dst - src) // 4) & 0x3FFFFFF)


def mov16b(rd, rn):
    return 0x4EA01C00 | (rn << 16) | (rn << 5) | rd


data = bytearray(open(path, "rb").read())
assert struct.unpack_from("<I", data, 0)[0] == 0xFEEDFACF, "not a thin 64-bit Mach-O"
# the original sequence: fmov s0,#9; fmul s1,s8,s0; fmov s2,#16; fmul s2,s11,s2; fcmp s1,s2
ORIGINAL = [0x1E245000, 0x1E200901, 0x1E261002, 0x1E220962, 0x1E222020]
found = list(struct.unpack_from("<5I", data, AT))
assert found == ORIGINAL, "unexpected instructions: " + " ".join(f"{w:08X}" for w in found)

if mode == "stretch":  # width = screen width (s8), height = screen height (s11), carry on
    new = [mov16b(14, 8), mov16b(13, 11), b_to(AT + 8, 0x4B5F4)]
elif mode == "zoom":  # height = screen height, width = height * 16 / 9 (wider than the screen)
    new = [0x1E245000, 0x1E261002, 0x1E220962, mov16b(13, 11), 0x1E20184E, b_to(AT + 20, 0x4B5F4)]
    # fmov s0,#9; fmov s2,#16; fmul s2,s11,s2; mov v13,v11; fdiv s14,s2,s0; b
elif mode == "fit43":  # for the game's 4:3 mode: width = screen width, height = width * 3 / 4
    # fmov s0,#0.75; fmul s13,s8,s0; mov v14,v8; b
    new = [0x1E2D1000, 0x1E20090D, mov16b(14, 8), b_to(AT + 12, 0x4B5F4)]
else:
    raise SystemExit("mode must be stretch, zoom or fit43")
struct.pack_into(f"<{len(new)}I", data, AT, *new)
open(path, "wb").write(data)
print(f"patched for {mode}: {len(new)} instructions")
