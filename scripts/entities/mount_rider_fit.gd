extends RefCounted
## Exact owner-reviewed body, seat and tack contracts, selected only when
## source hashes match. Explicit legacy rollback retains original geometry.
const FLAG := "--mount-rider-polish"
const LEGACY_FLAG := "--legacy-mount-rider-fit"
const PROFILES := {
	"deer": {"body": "res://assets/models/wildlife/deer.glb", "body_sha": "f65bbc06d3811fbbd451d533f18460c890870cdad8fe12530ddcbc06920d999a",
		"seat": Vector3(0.0, 1.52, 0.12), "pose": [67, 18, 12, 84, 17.0, 0, 28], "air_pose": [67, 18, 12, 84, 17.0, 0, 28],
		"saddle": "res://assets/models/gear/mounts/saddle_deer.glb", "saddle_sha": "a37b0412a74194cb193b3b7630e2b640a473aeb0986d5e8f9178193affd25353"},
	"tusked_boar": {"body": "res://assets/models/wildlife/tusked_boar.glb", "body_sha": "43d1dea2fc61a100b9046050b81bd37f275682395c2be7bf15135db07d2c7263",
		"seat": Vector3(0.0, 1.49, 0.15), "pose": [67, 35, 12, 52, -15.0, 0, 28], "air_pose": [67, 35, 12, 52, -15.0, 0, 28],
		"saddle": "res://assets/models/gear/mounts/saddle_boar.glb", "saddle_sha": "b1fc7d9372067ce1648880c449d15d5ef2d5da2c505dad41bd9923000e2ab008"},
	"azhdarchid": {"body": "res://assets/models/wildlife/azhdarchid.glb", "body_sha": "3de1ab1bb996c30702b8f8b6ab4e9128ef9fb9e94d1c119dfec9bee38e2e2dd6",
		"seat": Vector3(0.0, 1.3117726898513056, 0.15), "pose": [67, 38, 0, 84, 17.0, 0, 28], "air_pose": [98, 20, 36, 68, -22.0, 15, 28],
		"saddle": "res://assets/models/mount_fit_review/saddle_flyer_azhdarchid.glb", "saddle_sha": "dd93eaf0dfbfe1f618e65a07db1bb823d9cb5421950e93d8053b0c52d08b73b1"},
	"teratorn": {"body": "res://assets/models/wildlife/teratorn.glb", "body_sha": "a1e4c5ec6abeb99a858fac428a09ba2040827e88739fca06c316ea0cbff030de",
		"seat": Vector3(0.0, 1.3805232293473697, 0.1), "pose": [67, 40, 36, 84, 17.0, 0, 28], "air_pose": [98, 20, 36, 68, -22.0, 0, 28],
		"saddle": "res://assets/models/mount_fit_review/saddle_flyer_teratorn.glb", "saddle_sha": "cfdf1e6ee2f7d2457c20bd77ec005683f5fb50f50ededc07ba929df9a1f546ba"},
	"triceratops_ironfrill": {"body": "res://assets/models/mount_fit_review/triceratops_ironfrill.glb", "body_sha": "1823d3f5a0452efebcedba03091509607db58c053f8eedd18361ae8ce986b2e4",
		"seat": Vector3(0.0, 2.1021362835208066, 0.22), "pose": [67, 50, 36, 68, 1.0, 0, 28], "air_pose": [67, 50, 36, 68, 1.0, 0, 28],
		"saddle": "res://assets/models/mount_fit_review/saddle_triceratops.glb", "saddle_sha": "fab26ead14bc38698127a53e9da0f73ba87972435f44d5fad0e035f87bac121f"},
	"triceratops_ochrefrill": {"body": "res://assets/models/wildlife/triceratops_ochrefrill.glb", "body_sha": "8b219efad6d87b5e0c39e49f7f6096dce1e2b41789c96fb278c7d4ac5d60af93",
		"seat": Vector3(0.0, 1.82, 0.22), "pose": [67, 50, 36, 52, -15.0, 0, 28], "air_pose": [67, 50, 36, 52, -15.0, 0, 28],
		"saddle": "res://assets/models/mount_fit_review/saddle_triceratops_ochrefrill.glb", "saddle_sha": "ec8552283bb255839b33d645d5b08f28398c53dbfbaed5155d5ed5d2d3556227"},
	"triceratops_redshield": {"body": "res://assets/models/mount_fit_review/triceratops_redshield.glb", "body_sha": "0291934868b9360eede4e1868ef1a51a11c826ae3618945a9180d5ca252100e6",
		"seat": Vector3(0.0, 2.1021362835208066, 0.22), "pose": [67, 50, 36, 68, 1.0, 0, 28], "air_pose": [67, 50, 36, 68, 1.0, 0, 28],
		"saddle": "res://assets/models/mount_fit_review/saddle_triceratops.glb", "saddle_sha": "fab26ead14bc38698127a53e9da0f73ba87972435f44d5fad0e035f87bac121f"},
	"mammoth": {"body": "res://assets/models/wildlife/mammoth.glb", "body_sha": "965f6aa50131d95f5bfb4f6281b52f8342d78a98d9c39087ac9176a40598e325",
		"seat": Vector3(0.0, 2.76, 0.06), "pose": [78, 63.0, 24, 84, 6.0, 0, 28], "air_pose": [78, 63.0, 24, 84, 6.0, 0, 28],
		"saddle": "", "saddle_sha": ""},
}
static var _verified: Dictionary = {}


static func profile(slug: String) -> Dictionary:
	if LEGACY_FLAG in OS.get_cmdline_user_args() or not PROFILES.has(slug):
		return {}
	if not _verified.has(slug):
		var p: Dictionary = PROFILES[slug]
		var valid: bool = FileAccess.get_sha256(p.body) == p.body_sha and ResourceLoader.exists(p.body, "PackedScene")
		if not str(p.saddle).is_empty():
			valid = valid and FileAccess.get_sha256(p.saddle) == p.saddle_sha and ResourceLoader.exists(p.saddle, "PackedScene")
		_verified[slug] = valid
	return PROFILES[slug] if _verified[slug] else {}
