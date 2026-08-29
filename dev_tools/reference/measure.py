"""Dev-only visual metrics for target-vs-render comparison.

Segments the few objects we care about by colour signature and reports
everything NORMALISED TO THE BOARD'S INTERIOR FLOOR, so the numbers stay
comparable even though the two images have different pixel dimensions and
different board aspect ratios.

Usage: measure.py <image.png> <label>
"""
import sys
import numpy as np
from PIL import Image


def bbox(mask):
    ys, xs = np.where(mask)
    if len(ys) == 0:
        return None
    return xs.min(), ys.min(), xs.max(), ys.max()


def report(path, label):
    a = np.array(Image.open(path).convert('RGB')).astype(int)
    H, W, _ = a.shape
    lum = a.mean(axis=2)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]

    # Board = the dark graphite architecture. Ignore the top HUD strip.
    body = np.zeros_like(lum, dtype=bool)
    body[int(H * 0.07):, :] = True
    board = (lum < 150) & body
    bx0, by0, bx1, by1 = bbox(board)
    bw, bh = bx1 - bx0, by1 - by0

    # Interior floor: bright pixels strictly inside the board bbox.
    inner = np.zeros_like(lum, dtype=bool)
    inner[by0:by1, bx0:bx1] = True
    floor = (lum > 195) & inner
    fx0, fy0, fx1, fy1 = bbox(floor)
    fw, fh = fx1 - fx0, fy1 - fy0

    def norm(v, ref):
        return round(v / ref, 4)

    print(f"=== {label}  ({W}x{H}) ===")
    print(f"board   bbox=({bx0},{by0})-({bx1},{by1})  w={bw} h={bh}"
          f"  w/W={norm(bw, W)} h/H={norm(bh, H)}  aspect={norm(bw, bh)}")
    print(f"floor   w={fw} h={fh}  wall_thickness_px~{round(((bw - fw) / 2), 1)}"
          f"  wall/board_w={norm((bw - fw) / 2, bw)}")

    # Player: dark navy (blue clearly dominant, dark).
    navy = (b > r + 12) & (lum < 130) & inner
    pb = bbox(navy)
    if pb:
        px0, py0, px1, py1 = pb
        pw, ph = px1 - px0 + 1, py1 - py0 + 1
        print(f"player  w={pw} h={ph} aspect={norm(ph, pw)}"
              f"  w/floor_w={norm(pw, fw)} h/floor_h={norm(ph, fh)}"
              f"  cx={norm((px0 + px1) / 2 - fx0, fw)} cy={norm((py0 + py1) / 2 - fy0, fh)}"
              f"  colour={tuple(a[(py0 + py1) // 2, (px0 + px1) // 2])}")

    # Exit: mint (green dominant).
    mint = (g > r + 8) & (g > b + 4) & inner
    eb = bbox(mint)
    if eb:
        ex0, ey0, ex1, ey1 = eb
        ew, eh = ex1 - ex0 + 1, ey1 - ey0 + 1
        print(f"exit    w={ew} h={eh}  w/floor_w={norm(ew, fw)}"
              f"  cx={norm((ex0 + ex1) / 2 - fx0, fw)} cy={norm((ey0 + ey1) / 2 - fy0, fh)}"
              f"  colour={tuple(a[(ey0 + ey1) // 2, (ex0 + ex1) // 2])}")

    # Plate: warm bronze (red dominant, mid-bright).
    bronze = (r > b + 35) & (r > 140) & (lum > 120) & inner
    plb = bbox(bronze)
    if plb:
        qx0, qy0, qx1, qy1 = plb
        qw, qh = qx1 - qx0 + 1, qy1 - qy0 + 1
        print(f"plate   w={qw} h={qh}  w/floor_w={norm(qw, fw)}"
              f"  cx={norm((qx0 + qx1) / 2 - fx0, fw)} cy={norm((qy0 + qy1) / 2 - fy0, fh)}"
              f"  colour={tuple(a[(qy0 + qy1) // 2, (qx0 + qx1) // 2])}")

    # Global value distribution — how much of the frame is dark mass.
    print(f"mass    dark<120={round((lum < 120).mean(), 4)}"
          f"  mid120-200={round(((lum >= 120) & (lum < 200)).mean(), 4)}"
          f"  light>=200={round((lum >= 200).mean(), 4)}")
    return dict(bx0=bx0, by0=by0, bx1=bx1, by1=by1, fx0=fx0, fy0=fy0, fx1=fx1, fy1=fy1)


if __name__ == '__main__':
    report(sys.argv[1], sys.argv[2])
