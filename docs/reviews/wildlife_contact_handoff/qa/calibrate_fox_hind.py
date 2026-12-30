"""Reproduce fox hind marker medians from the exact approved GLB. Never writes assets."""
import sys, json, struct, hashlib
from pathlib import Path
import numpy as np
BASE = "df3a137f8497a553ff7e7caa6b876d503fdc290581db16fcc1d48f5b2d316beb"
p = Path(sys.argv[1])
b = p.read_bytes()
assert hashlib.sha256(b).hexdigest() == BASE
n = struct.unpack_from("<I",b,12)[0]
g = json.loads(b[20:20+n]); buf = b[28+n:]
types={5120:"b",5121:"B",5122:"h",5123:"H",5125:"I",5126:"f"}; widths={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}
def values(i):
    a=g["accessors"][i];v=g["bufferViews"][a["bufferView"]]
    fmt="<"+types[a["componentType"]]*widths[a["type"]];sz=struct.calcsize(fmt)
    off=v.get("byteOffset",0)+a.get("byteOffset",0);stride=v.get("byteStride",sz)
    return np.asarray([struct.unpack_from(fmt,buf,off+k*stride) for k in range(a["count"])])
ns=g["nodes"];n=next(x for x in ns if "mesh" in x and "skin" in x)
skin=g["skins"][n["skin"]];names=[ns[i]["name"] for i in skin["joints"]]
inv=values(skin["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)
out={}
for side,marker in [("L","HitZone_Legs_HL"),("R","HitZone_Legs_HR")]:
    j=names.index("Hind."+side);pts=[]
    for pr in g["meshes"][n["mesh"]]["primitives"]:
        a=pr["attributes"];x=values(a["POSITION"]);w=values(a["WEIGHTS_0"]).astype(float)
        w/=np.maximum(w.sum(1,keepdims=True),1e-12);ji=values(a["JOINTS_0"])
        mask=np.sum(w*(ji==j),axis=1)>.55
        pts.extend((np.c_[x[mask],np.ones(mask.sum())]@inv[j].T)[:,:3])
    median=np.median(np.asarray(pts),axis=0)
    orig=next(n for n in ns if n["name"]==marker)
    out[marker]={"bone":"Hind."+side,"weighted_vertices":len(pts),"source_local_origin":orig["translation"],"fitted_local_origin":np.round(median,4).tolist()}
print(json.dumps({"approved_sha256":BASE,"method":"median bone-local position of vertices with >0.55 combined weight on Hind joint","runtime_only":True,"markers":out},indent=2))
