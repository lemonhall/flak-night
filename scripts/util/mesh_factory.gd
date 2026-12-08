class_name MeshFactory
extends RefCounted
## Procedural mesh helpers. Everything is built at runtime, no external art.

static var _mat_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}

static func tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = load(path)
	_tex_cache[path] = t
	return t

static func mat(color: Color, metallic := 0.0, roughness := 0.55, emission := Color(0, 0, 0), energy := 0.0) -> StandardMaterial3D:
	var key := "%s|%.3f|%.3f|%s|%.2f" % [color.to_html(), metallic, roughness, emission.to_html(), energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	_mat_cache[key] = m
	return m

static func glass(tint := Color(0.10, 0.13, 0.16, 0.55)) -> StandardMaterial3D:
	var key := "glass|%s" % tint.to_html()
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.metallic = 0.35
	m.roughness = 0.06
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	_mat_cache[key] = m
	return m

static func additive(texture: Texture2D, color := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_receive_shadows = true
	m.no_depth_test = false
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func unshaded_billboard(texture: Texture2D, color := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = texture
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_receive_shadows = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func mesh(parent: Node, m: Mesh, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE, nm := "Mesh") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	mi.name = nm
	parent.add_child(mi)
	return mi

static func box(parent: Node, size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO, nm := "Box") -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh(parent, m, material, pos, rot, Vector3.ONE, nm)

static func cylinder(parent: Node, top_r: float, bottom_r: float, height: float, pos: Vector3, material: Material, rot := Vector3.ZERO, sides := 20, nm := "Cyl") -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return mesh(parent, m, material, pos, rot, Vector3.ONE, nm)

static func sphere(parent: Node, radius: float, pos: Vector3, material: Material, scl := Vector3.ONE, segments := 24, nm := "Sphere") -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segments
	m.rings = maxi(6, segments / 2)
	return mesh(parent, m, material, pos, Vector3.ZERO, scl, nm)

static func capsule(parent: Node, radius: float, height: float, pos: Vector3, material: Material, rot := Vector3.ZERO, nm := "Capsule") -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 16
	m.rings = 4
	return mesh(parent, m, material, pos, rot, Vector3.ONE, nm)

static func torus(parent: Node, inner: float, outer: float, pos: Vector3, material: Material, rot := Vector3.ZERO, nm := "Torus") -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 24
	m.ring_segments = 8
	return mesh(parent, m, material, pos, rot, Vector3.ONE, nm)

# ---------------------------------------------------------------- custom mesh

static func build_surface(verts: PackedVector3Array, tris: PackedInt32Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in verts.size():
		normals[i] = Vector3.ZERO
	for i in range(0, tris.size(), 3):
		var ia := tris[i]
		var ib := tris[i + 1]
		var ic := tris[i + 2]
		if ia >= verts.size() or ib >= verts.size() or ic >= verts.size():
			continue
		var n := (verts[ib] - verts[ia]).cross(verts[ic] - verts[ia])
		if n.length_squared() < 1e-14:
			continue
		normals[ia] += n
		normals[ib] += n
		normals[ic] += n
	# emit non-indexed triangles: vertex order must match the triangle list
	for i in range(0, tris.size(), 3):
		var ia := tris[i]
		var ib := tris[i + 1]
		var ic := tris[i + 2]
		if ia >= verts.size() or ib >= verts.size() or ic >= verts.size():
			continue
		for idx in [ia, ib, ic]:
			var n := normals[idx]
			if n.length_squared() < 1e-14:
				n = Vector3.UP
			else:
				n = n.normalized()
			st.set_normal(n)
			st.set_uv(Vector2(0, 0))
			st.add_vertex(verts[idx])
	return st.commit()

static func ellipse_ring(center: Vector3, rx: float, ry: float, sides := 20) -> Array:
	var out: Array = []
	for i in sides:
		var a := TAU * float(i) / float(sides)
		out.append(center + Vector3(cos(a) * rx, sin(a) * ry, 0.0))
	return out

const AIRFOIL := [
	Vector2(0.0, 0.0), Vector2(0.04, 0.42), Vector2(0.14, 0.62), Vector2(0.32, 0.68),
	Vector2(0.55, 0.52), Vector2(0.8, 0.26), Vector2(1.0, 0.02),
	Vector2(0.82, -0.14), Vector2(0.58, -0.26), Vector2(0.34, -0.3), Vector2(0.14, -0.24), Vector2(0.04, -0.12)
]

static func airfoil_ring(le: Vector3, chord_dir: Vector3, up: Vector3, chord: float, thick: float) -> Array:
	var out: Array = []
	var cd := chord_dir.normalized()
	var ud := up.normalized()
	for p in AIRFOIL:
		out.append(le + cd * (p.x * chord) + ud * (p.y * thick))
	return out

static func loft(rings: Array, cap_start := false, cap_end := false) -> ArrayMesh:
	var verts := PackedVector3Array()
	var tris := PackedInt32Array()
	if rings.size() < 2 or rings[0].size() < 3:
		return ArrayMesh.new()
	var n_ring: int = rings[0].size()
	for ring in rings:
		for p in ring:
			verts.append(p)
	var flip := false
	var c0 := Vector3.ZERO
	for p in rings[0]:
		c0 += p
	c0 /= float(n_ring)
	var a0: Vector3 = rings[0][0]
	var b0: Vector3 = rings[0][1]
	var c1: Vector3 = rings[1][1]
	flip = (b0 - a0).cross(c1 - a0).dot(a0 - c0) < 0.0

	for i in rings.size() - 1:
		var base0 := i * n_ring
		var base1 := (i + 1) * n_ring
		for s in n_ring:
			var s2 := (s + 1) % n_ring
			var a := base0 + s
			var b := base0 + s2
			var c := base1 + s2
			var d := base1 + s
			if flip:
				tris.append_array([a, c, b, a, d, c])
			else:
				tris.append_array([a, b, c, a, c, d])

	if cap_start:
		_add_cap(verts, tris, 0, n_ring, rings, 0)
	if cap_end:
		_add_cap(verts, tris, (rings.size() - 1) * n_ring, n_ring, rings, rings.size() - 1)
	return build_surface(verts, tris)

static func _add_cap(verts: PackedVector3Array, tris: PackedInt32Array, base: int, count: int, rings: Array, ring_index: int) -> void:
	var center := Vector3.ZERO
	for i in count:
		center += verts[base + i]
	center /= float(count)
	var other_idx := 1 if ring_index == 0 else ring_index - 1
	var oc := Vector3.ZERO
	for p in rings[other_idx]:
		oc += p
	oc /= float(rings[other_idx].size())
	var outward := (center - oc).normalized()
	var ci := verts.size()
	verts.append(center)
	for i in count:
		var ia := base + i
		var ib := base + ((i + 1) % count)
		var n := (verts[ib] - verts[ia]).cross(center - verts[ia])
		if n.dot(outward) < 0.0:
			tris.append_array([ci, ib, ia])
		else:
			tris.append_array([ci, ia, ib])
