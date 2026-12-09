"""Rewrite GLB vertex weights and in-range UVs as normalized 16-bit (core glTF 2.0, no extension).

Godot keeps imported bone weights at 16-bit and, with mesh compression on, UVs at 16-bit, so this
matches the precision the game already renders with. Positions, normals, indices, animation and
materials are copied byte for byte.

Step 1 of docs/design/ASSET_SPACE_REDUCTION.md, applied to assets/models in Job 11. Run it on every new or
re-exported GLB, because Blender writes float weights and UVs.

usage: quantize_glb.py [--check | --list] <file-or-dir>...
  --check  report the saving without writing
  --list   print each GLB that still holds float weights or 0-1 UVs, without writing
"""
import json, os, struct, sys

F32, U16 = 5126, 5123
NUM = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def pad4(b, fill=b'\0'):
    return b + fill * (-len(b) % 4)


def read(data):
    magic, ver, length = struct.unpack_from('<III', data, 0)
    assert magic == 0x46546C67 and ver == 2
    off, js, binc = 12, None, b''
    while off < length:
        clen, ctype = struct.unpack_from('<II', data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == 0x4E4F534A:
            js = json.loads(chunk)
        elif ctype == 0x004E4942:
            binc = chunk
        off += 8 + clen
    return js, binc


def floats(binc, view, acc):
    n = acc['count'] * NUM[acc['type']]
    return struct.unpack_from('<%df' % n, binc, view.get('byteOffset', 0) + acc.get('byteOffset', 0))


def quant_weights(vals):
    out = []
    for i in range(0, len(vals), 4):
        q = vals[i:i + 4]
        s = sum(q)
        if s <= 0:
            out += [65535, 0, 0, 0]
            continue
        r = [int(round(x / s * 65535)) for x in q]
        r[r.index(max(r))] += 65535 - sum(r)
        out += r
    return struct.pack('<%dH' % len(out), *out)


def convert(path, check=False):
    data = open(path, 'rb').read()
    js, binc = read(data)
    accs, views = js.get('accessors', []), js.get('bufferViews', [])
    users = {}
    for i, a in enumerate(accs):
        if 'bufferView' in a:
            users.setdefault(a['bufferView'], []).append(i)
    targets = {}
    for mesh in js.get('meshes', []):
        for prim in mesh['primitives']:
            for name, ai in prim['attributes'].items():
                if name.startswith('WEIGHTS_') or name.startswith('TEXCOORD_'):
                    targets[ai] = name.split('_')[0]
    new_view = {}
    for ai, kind in targets.items():
        a = accs[ai]
        if a['componentType'] != F32 or a.get('sparse') or 'bufferView' not in a:
            continue
        vi = a['bufferView']
        v = views[vi]
        if len(users[vi]) != 1 or 'byteStride' in v:
            continue
        vals = floats(binc, v, a)
        if kind == 'WEIGHTS':
            packed = quant_weights(vals)
        else:
            if min(vals) < 0.0 or max(vals) > 1.0:
                continue
            packed = struct.pack('<%dH' % len(vals), *[int(round(x * 65535)) for x in vals])
        new_view[vi] = packed
        a['componentType'] = U16
        a['normalized'] = True
        a.pop('byteOffset', None)
        a.pop('min', None)
        a.pop('max', None)
    if not new_view:
        return len(data), len(data)
    out = bytearray()
    for vi, v in enumerate(views):
        if vi in new_view:
            seg = new_view[vi]
        else:
            o = v.get('byteOffset', 0)
            seg = binc[o:o + v['byteLength']]
        while len(out) % 4:
            out.append(0)
        v['byteOffset'] = len(out)
        v['byteLength'] = len(seg)
        out += seg
    js['buffers'][0]['byteLength'] = len(out)
    jbytes = pad4(json.dumps(js, separators=(',', ':')).encode(), b' ')
    bbytes = pad4(bytes(out))
    total = 12 + 8 + len(jbytes) + 8 + len(bbytes)
    result = struct.pack('<III', 0x46546C67, 2, total) + struct.pack('<II', len(jbytes), 0x4E4F534A) + jbytes \
        + struct.pack('<II', len(bbytes), 0x004E4942) + bbytes
    if not check:
        open(path, 'wb').write(result)
    return len(data), len(result)


def main(argv):
    listing = '--list' in argv
    check = '--check' in argv or listing
    paths = []
    for p in [a for a in argv if a not in ('--check', '--list')]:
        if os.path.isdir(p):
            for dp, _, fn in os.walk(p):
                paths += [os.path.join(dp, f) for f in fn if f.endswith('.glb')]
        else:
            paths.append(p)
    before = after = 0
    for p in sorted(paths):
        b, a = convert(p, check)
        before += b
        after += a
        if listing and a != b:
            print(p)
    if listing:
        return
    print('%d files: %.2f MiB -> %.2f MiB (saved %.2f MiB)%s' % (len(paths), before / 1048576, after / 1048576,
          (before - after) / 1048576, ' [check only]' if check else ''))


if __name__ == '__main__':
    main(sys.argv[1:])
