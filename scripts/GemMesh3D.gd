class_name GemMesh3D
extends RefCounted
# GemMesh3D.gd — Generator mesh 3D faceted crystal/diamond & material PBR berkilau untuk Sugar Gem Rush 3D.

static var _mesh_cache: Dictionary = {}

static func get_gem_mesh(shape_id: int) -> ArrayMesh:
	var key: int = shape_id % 6
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = null
	match key:
		0:
			mesh = _build_brilliant_diamond(8, 0.44, 0.28, 0.24, 0.36) # Ruby Brilliant Cut
		1:
			mesh = _build_bipyramid(6, 0.43, 0.38, 0.38)              # Sapphire Hex Crystal
		2:
			mesh = _build_brilliant_diamond(8, 0.43, 0.32, 0.20, 0.28) # Topaz Cushion Octagon
		3:
			mesh = _build_emerald_cut(0.36, 0.42, 0.24)                # Emerald Rectangular Cut
		4:
			mesh = _build_bipyramid(5, 0.44, 0.40, 0.36)               # Amethyst Star Gem
		_:
			mesh = _build_brilliant_diamond(6, 0.44, 0.26, 0.24, 0.34) # Solar Hex Brilliant
	_mesh_cache[key] = mesh
	return mesh

static func get_prism_mesh() -> ArrayMesh:
	if _mesh_cache.has(99):
		return _mesh_cache[99] as ArrayMesh
	var m: ArrayMesh = _build_bipyramid(8, 0.46, 0.46, 0.46)
	_mesh_cache[99] = m
	return m

static func make_gem_material(col: Color, is_rainbow: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = 0.28 if not is_rainbow else 0.42
	mat.roughness = 0.10
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.95
	mat.clearcoat_roughness = 0.06
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.38 if not is_rainbow else 0.72
	mat.rim_enabled = true
	mat.rim = 0.65
	mat.rim_tint = 0.6
	return mat

static func make_ice_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.58, 0.92, 1.0, 0.36)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic = 0.15
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.85, 1.0)
	mat.emission_energy_multiplier = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func _add_flat_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n: Vector3 = (b - a).cross(c - a).normalized()
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_normal(n)
	st.add_vertex(c)

static func _build_brilliant_diamond(sides: int, r_mid: float, r_top: float, h_top: float, h_bot: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top_ctr := Vector3(0.0, h_top, 0.0)
	var bot_tip := Vector3(0.0, -h_bot, 0.0)
	for i in range(sides):
		var a0: float = float(i) * TAU / float(sides)
		var a1: float = float(i + 1) * TAU / float(sides)
		var t0 := Vector3(cos(a0) * r_top, h_top, sin(a0) * r_top)
		var t1 := Vector3(cos(a1) * r_top, h_top, sin(a1) * r_top)
		var m0 := Vector3(cos(a0) * r_mid, 0.04, sin(a0) * r_mid)
		var m1 := Vector3(cos(a1) * r_mid, 0.04, sin(a1) * r_mid)
		# Table (top cap)
		_add_flat_tri(st, top_ctr, t1, t0)
		# Crown facets
		_add_flat_tri(st, t0, t1, m1)
		_add_flat_tri(st, t0, m1, m0)
		# Pavilion (bottom cone)
		_add_flat_tri(st, m0, m1, bot_tip)
	return st.commit()

static func _build_bipyramid(sides: int, rad: float, h_top: float, h_bot: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top_tip := Vector3(0.0, h_top, 0.0)
	var bot_tip := Vector3(0.0, -h_bot, 0.0)
	for i in range(sides):
		var a0: float = float(i) * TAU / float(sides)
		var a1: float = float(i + 1) * TAU / float(sides)
		var m0 := Vector3(cos(a0) * rad, 0.0, sin(a0) * rad)
		var m1 := Vector3(cos(a1) * rad, 0.0, sin(a1) * rad)
		_add_flat_tri(st, top_tip, m1, m0)
		_add_flat_tri(st, m0, m1, bot_tip)
	return st.commit()

static func _build_emerald_cut(rx: float, rz: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ch: float = 0.28
	var ring: Array = [
		Vector2(rx * (1.0 - ch), rz),
		Vector2(rx, rz * (1.0 - ch)),
		Vector2(rx, -rz * (1.0 - ch)),
		Vector2(rx * (1.0 - ch), -rz),
		Vector2(-rx * (1.0 - ch), -rz),
		Vector2(-rx, -rz * (1.0 - ch)),
		Vector2(-rx, rz * (1.0 - ch)),
		Vector2(-rx * (1.0 - ch), rz),
	]
	var top_ctr := Vector3(0.0, h, 0.0)
	var bot_ctr := Vector3(0.0, -h, 0.0)
	var n: int = ring.size()
	for i in range(n):
		var p0: Vector2 = ring[i] as Vector2
		var p1: Vector2 = ring[(i + 1) % n] as Vector2
		var t0 := Vector3(p0.x * 0.72, h, p0.y * 0.72)
		var t1 := Vector3(p1.x * 0.72, h, p1.y * 0.72)
		var m0 := Vector3(p0.x, 0.0, p0.y)
		var m1 := Vector3(p1.x, 0.0, p1.y)
		var b0 := Vector3(p0.x * 0.72, -h, p0.y * 0.72)
		var b1 := Vector3(p1.x * 0.72, -h, p1.y * 0.72)
		_add_flat_tri(st, top_ctr, t0, t1)
		_add_flat_tri(st, t0, m0, m1)
		_add_flat_tri(st, t0, m1, t1)
		_add_flat_tri(st, m0, b0, b1)
		_add_flat_tri(st, m0, b1, m1)
		_add_flat_tri(st, bot_ctr, b1, b0)
	return st.commit()
