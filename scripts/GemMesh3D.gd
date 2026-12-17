class_name GemMesh3D
extends RefCounted
# GemMesh3D.gd — Generator mesh 3D faceted crystal/diamond dengan kontras facet tajam (vertex-shaded + PBR clearcoat).

static var _mesh_cache: Dictionary = {}

static func get_gem_mesh(shape_id: int) -> ArrayMesh:
	var key: int = shape_id % 6
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = null
	match key:
		0:
			mesh = _build_cushion_gem(8, 0.45, 0.30, 0.22, 0.24)   # Ruby Octagon Faceted
		1:
			mesh = _build_cushion_gem(6, 0.46, 0.29, 0.24, 0.24)   # Sapphire Hex Faceted
		2:
			mesh = _build_cushion_gem(8, 0.45, 0.31, 0.22, 0.24)   # Topaz Gold Octagon
		3:
			mesh = _build_emerald_cut(0.39, 0.44, 0.22)            # Emerald Cut Beveled
		4:
			mesh = _build_cushion_gem(5, 0.46, 0.28, 0.24, 0.24)   # Amethyst Pentagon Cut
		_:
			mesh = _build_cushion_gem(6, 0.45, 0.30, 0.23, 0.24)   # Solar Hex Cut
	_mesh_cache[key] = mesh
	return mesh

static func get_prism_mesh() -> ArrayMesh:
	if _mesh_cache.has(99):
		return _mesh_cache[99] as ArrayMesh
	var m: ArrayMesh = _build_cushion_gem(8, 0.47, 0.26, 0.28, 0.28)
	_mesh_cache[99] = m
	return m

static func make_gem_material(col: Color, is_rainbow: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.vertex_color_use_as_albedo = true
	mat.metallic = 0.22 if not is_rainbow else 0.38
	mat.roughness = 0.08
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.clearcoat_enabled = true
	mat.clearcoat = 1.0
	mat.clearcoat_roughness = 0.05
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.14 if not is_rainbow else 0.45
	mat.rim_enabled = true
	mat.rim = 0.72
	mat.rim_tint = 0.45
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

static func _add_shaded_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, shade: float) -> void:
	var n: Vector3 = (b - a).cross(c - a).normalized()
	var vc := Color(shade, shade, shade, 1.0)
	st.set_color(vc)
	st.set_normal(n)
	st.add_vertex(a)
	st.set_color(vc)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_color(vc)
	st.set_normal(n)
	st.add_vertex(c)

static func _build_cushion_gem(sides: int, r_mid: float, r_top: float, h_top: float, h_bot: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top_ctr := Vector3(0.0, h_top, 0.0)
	var bot_tip := Vector3(0.0, -h_bot, 0.0)
	for i in range(sides):
		var a0: float = float(i) * TAU / float(sides) + PI / float(sides)
		var a1: float = float(i + 1) * TAU / float(sides) + PI / float(sides)
		var t0 := Vector3(cos(a0) * r_top, h_top, sin(a0) * r_top)
		var t1 := Vector3(cos(a1) * r_top, h_top, sin(a1) * r_top)
		var m0 := Vector3(cos(a0) * r_mid, 0.02, sin(a0) * r_mid)
		var m1 := Vector3(cos(a1) * r_mid, 0.02, sin(a1) * r_mid)
		# Arah cahaya virtual dari kiri-atas (-x, -z) untuk kontras facet kristal tajam!
		var mid_ang: float = (a0 + a1) * 0.5
		var light_dot: float = clampf(-cos(mid_ang) * 0.65 - sin(mid_ang) * 0.75, -1.0, 1.0)
		var table_sh: float = 1.08 + light_dot * 0.14
		var crown_sh: float = 0.84 + light_dot * 0.34
		var pav_sh: float = 0.52 + light_dot * 0.18
		# Table (permukaan atas berkilau)
		_add_shaded_tri(st, top_ctr, t1, t0, table_sh)
		# Crown bevel facets (kontras tajam terang-gelap per sisi!)
		_add_shaded_tri(st, t0, t1, m1, crown_sh)
		_add_shaded_tri(st, t0, m1, m0, crown_sh * 0.94)
		# Pavilion bawah
		_add_shaded_tri(st, m0, m1, bot_tip, pav_sh)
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
		var mid: Vector2 = (p0 + p1).normalized()
		var light_dot: float = clampf(-mid.x * 0.65 - mid.y * 0.75, -1.0, 1.0)
		var t0 := Vector3(p0.x * 0.66, h, p0.y * 0.66)
		var t1 := Vector3(p1.x * 0.66, h, p1.y * 0.66)
		var m0 := Vector3(p0.x, 0.0, p0.y)
		var m1 := Vector3(p1.x, 0.0, p1.y)
		var b0 := Vector3(p0.x * 0.66, -h, p0.y * 0.66)
		var b1 := Vector3(p1.x * 0.66, -h, p1.y * 0.66)
		_add_shaded_tri(st, top_ctr, t0, t1, 1.08 + light_dot * 0.12)
		_add_shaded_tri(st, t0, m0, m1, 0.84 + light_dot * 0.34)
		_add_shaded_tri(st, t0, m1, t1, 0.80 + light_dot * 0.34)
		_add_shaded_tri(st, m0, b0, b1, 0.54 + light_dot * 0.18)
		_add_shaded_tri(st, m0, b1, m1, 0.50 + light_dot * 0.18)
		_add_shaded_tri(st, bot_ctr, b1, b0, 0.45)
	return st.commit()
