"""Read exact approved GLBs; reproduce bone-local marker and hoof calibration without modifying meshes."""
import hashlib, json, struct
from pathlib import Path
import numpy as np

EXPECTED = {
    "european_mouflon": "ea4d9cdf756ed0072f7d45f840670ee22ad2ab23cd96471b216d66b03dcd435a",
    "wild_yak": "467b07c8b5c582100483f998bfb2d7aa8e8c0e0fa7f4a51d644947e323fa9158",
}
out={}
for species, expected in EXPECTED.items():
    path=Path("assets/models/regional_review/earthroot_highlands")/(species+".glb")
    b=path.read_bytes()
    assert hashlib.sha256(b).hexdigest()==expected
    count=struct.unpack_from("<I",b,12)[0]
    g=json.loads(b[20:20+count]);buf=b[28+count:]
    def values(i):
        a=g["accessors"][i];v=g["bufferViews"][a["bufferView"]]
        fmt="<"+{5120:"b",5121:"B",5122:"h",5123:"H",5125:"I",5126:"f"}[a["componentType"]]*{"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]]
        sz=struct.calcsize(fmt);off=v.get("byteOffset",0)+a.get("byteOffset",0);stride=v.get("byteStride",sz)
        return np.asarray([struct.unpack_from(fmt,buf,off+k*stride) for k in range(a["count"])])
    ns=g["nodes"]; mesh=next(n for n in ns if "mesh" in n and "skin" in n)
    skin=g["skins"][mesh["skin"]];names=[ns[i]["name"] for i in skin["joints"]]
    inv=values(skin["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)
    def weighted(bone):
        j=names.index(bone);points=[]
        for pr in g["meshes"][mesh["mesh"]]["primitives"]:
            a=pr["attributes"];x=values(a["POSITION"]);w=values(a["WEIGHTS_0"]).astype(float)
            w/=np.maximum(w.sum(1,keepdims=True),1e-12);ji=values(a["JOINTS_0"])
            points.extend(x[np.sum(w*(ji==j),axis=1)>.55])
        xyz=np.asarray(points); local=(np.c_[xyz,np.ones(len(xyz))]@inv[j].T)[:,:3]
        return xyz,local
    result={"sha256":expected}
    if species=="european_mouflon":
        for side,marker in [("L","HitZone_Legs_HL"),("R","HitZone_Legs_HR")]:
            x,local=weighted("Hind."+side)
            result[marker]={"weighted_vertices":len(x),"median":np.round(np.median(local,axis=0),4).tolist(),"original":next(n for n in ns if n["name"]==marker)["translation"]}
    else:
        x,local=weighted("FootFore.R");i=int(np.argmin(x[:,1]))
        result["fore_r_lowest_vertex"]={"mesh_local":np.round(x[i],8).tolist(),"bone_local":np.round(local[i],8).tolist(),"weighted_vertices":len(x)}
    out[species]=result
print(json.dumps(out,indent=2))
