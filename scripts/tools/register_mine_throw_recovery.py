#!/usr/bin/env python3
"""Register the standing recovery source against idle without changing scale.

Run with --baseline pointing to a preserved actor metadata/PNG snapshot. The
snapshot must contain the 60-frame recovery, including its existing idle end.
"""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from retarget_heavy_walk import sole


def smoothstep(t):
    t = np.clip(t, 0., 1.)
    return t * t * (3. - 2. * t)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--baseline', type=Path, required=True)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    actors = root / 'scripts/actors'
    art = root / 'assets/art/actors/hood_boy/hug_mime_v2/hug_recover'

    def constant(filename, name):
        prefix, data = (args.baseline / filename).read_text().split(f'const {name} := ', 1)
        values, tail = data.split('\n', 1)
        return prefix + f'const {name} := ', json.loads(values), '\n' + tail

    def save_constant(filename, name, key, value):
        # Only replace this clip; a preserved snapshot must never roll back
        # unrelated animation work made since it was taken.
        target = actors / filename
        prefix, data = target.read_text().split(f'const {name} := ', 1)
        values, tail = data.split('\n', 1)
        current = json.loads(values)
        current[key] = value
        target.write_text(prefix + f'const {name} := ' + json.dumps(current, separators=(',', ':')) + '\n' + tail)

    _, clips, _ = constant('hood_actor_manifest.gd', 'CLIPS')
    _, eyes, _ = constant('hood_eye_tracks.gd', 'DATA')
    clip = clips['hug_recover']
    assert clip['frames'] == 60
    size = (clip['canvas'],) * 2
    lines = (args.baseline / 'hood_actor_soles.gd').read_text().splitlines()
    prefix = '\t"hug_recover": '
    row = next(i for i, line in enumerate(lines) if line.startswith(prefix))
    soles = json.loads(lines[row][len(prefix):].rstrip(','))

    def full(index):
        frame = Image.open(args.baseline / 'hug_recover' / f'f_{index:03}.png').convert('RGBA')
        canvas = Image.new('RGBA', size)
        canvas.paste(frame, tuple(clip['rects'][index][:2]))
        return canvas

    def save(index, frame):
        left, top, right, bottom = frame.getchannel('A').getbbox()
        rect = (left - 5, top - 5, right + 5, bottom + 5)
        cropped = frame.crop(rect)
        cropped.save(art / f'f_{index:03}.png')
        clip['rects'][index] = [rect[0], rect[1], cropped.width, cropped.height]
        soles[index] = sole(np.asarray(cropped)[..., 3])

    # A fixed five-source-pixel registration matches the hood, torso and foot
    # centers jointly. It is established during weight return, before upright;
    # it is not calculated from each frame's bounds. Root, Y and scale stay put.
    shift = 5.0
    upright = None
    for index in range(21, 48):
        dx = shift * float(smoothstep((index - 20) / 23.))
        frame = full(index).transform(size, Image.Transform.AFFINE,
                                     (1, 0, -dx, 0, 1, 0), Image.Resampling.BICUBIC)
        eyes['hug_recover'][index][0] = round(eyes['hug_recover'][index][0] + dx, 4)
        save(index, frame)
        upright = frame

    def distance(frame):
        mask = np.asarray(frame.getchannel('A')) > 127
        return ndimage.distance_transform_edt(mask) - ndimage.distance_transform_edt(~mask)

    start = distance(upright)
    end = distance(full(59))
    start_eye = np.asarray(eyes['hug_recover'][47])
    end_eye = np.asarray(eyes['hug_recover'][59])
    for index in range(48, 59):
        weight = float(smoothstep((index - 47) / 12.))
        field = (1. - weight) * start + weight * end
        alpha = (np.clip((field + .6) / 1.2, 0, 1) * 255).astype(np.uint8)
        frame = Image.new('RGBA', size)
        frame.putalpha(Image.fromarray(alpha))
        eye = np.round((1. - weight) * start_eye + weight * end_eye, 4)
        x, y = eye[:2] + clip['root']
        ImageDraw.Draw(frame).ellipse((x - 1.5, y - 2.2, x + 1.5, y + 2.2), fill=(255, 125, 16, 255))
        eyes['hug_recover'][index] = eye.tolist()
        save(index, frame)

    save_constant('hood_actor_manifest.gd', 'CLIPS', 'hug_recover', clip)
    save_constant('hood_eye_tracks.gd', 'DATA', 'hug_recover', eyes['hug_recover'])
    lines = (actors / 'hood_actor_soles.gd').read_text().splitlines()
    row = next(i for i, line in enumerate(lines) if line.startswith(prefix))
    lines[row] = prefix + json.dumps(soles, separators=(',', ':')) + ','
    (actors / 'hood_actor_soles.gd').write_text('\n'.join(lines) + '\n')


if __name__ == '__main__':
    main()
