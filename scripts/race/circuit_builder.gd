class_name CircuitBuilder
extends Node3D
## Procedurally constructs a smooth closed-loop 3D racing circuit from a Path3D:
## asphalt road ribbon, edge curbs, solid BoxShape3D safety barriers,
## start/finish gantry, tiered grandstands, MultiMesh spectators, and floodlights.

@export var race_path_node: NodePath = ^"../RacePath"
@export var road_width: float = 24.0
@export var segments: int = 200
@export var barrier_height: float = 1.7
@export var barrier_offset_extra: float = 1.4

var race_path: Path3D
var _track_length: float = 1000.0

func _resolve_race_path() -> Path3D:
	if race_path != null and is_instance_valid(race_path):
		return race_path
	if not race_path_node.is_empty():
		race_path = get_node_or_null(race_path_node) as Path3D
	if race_path == null and get_parent() != null:
		race_path = get_parent().get_node_or_null("RacePath") as Path3D
	return race_path

func build_circuit() -> void:
	var rp := _resolve_race_path()
	if rp == null or rp.curve == null:
		push_error("CircuitBuilder: race_path or curve is missing.")
		return

	_track_length = maxf(rp.curve.get_baked_length(), 10.0)
	_build_road_surface()
	_build_barriers()
	_build_start_finish_gantry()
	_build_trackside_lights_and_grandstands()

func get_grid_transforms(count: int = 8) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	var rp := _resolve_race_path()
	if rp == null or rp.curve == null:
		return transforms

	var curve := race_path.curve
	var length := curve.get_baked_length()

	for i in count:
		var row := i / 2
		var col := i % 2
		var dist_behind := 10.0 + float(row) * 9.5 + float(col) * 3.5
		var off := fposmod(length - dist_behind, length)
		var next_off := fposmod(off + 2.5, length)

		var p0 := race_path.to_global(curve.sample_baked(off, true))
		var p1 := race_path.to_global(curve.sample_baked(next_off, true))
		var tangent := (p1 - p0)
		tangent.y = 0.0
		tangent = tangent.normalized() if tangent.length_squared() > 0.001 else Vector3.FORWARD

		var right := tangent.cross(Vector3.UP).normalized()
		var lateral := -4.2 if col == 0 else 4.2
		var pos := p0 + right * lateral + Vector3.UP * 0.18
		# VehicleBody3D forward is +Z; looking_at(-tangent) aligns +Z with tangent
		var basis := Basis.looking_at(-tangent, Vector3.UP)
		transforms.append(Transform3D(basis, pos))

	return transforms

func _sample_frame(dist: float) -> Dictionary:
	var curve := race_path.curve
	var d0 := fposmod(dist, _track_length)
	var d1 := fposmod(dist + 1.5, _track_length)
	var p0 := race_path.to_global(curve.sample_baked(d0, true))
	var p1 := race_path.to_global(curve.sample_baked(d1, true))
	var fwd := p1 - p0
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
	var right := fwd.cross(Vector3.UP).normalized()
	return {"pos": p0, "fwd": fwd, "right": right}

func _build_road_surface() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_w := road_width * 0.5
	var step := _track_length / float(segments)

	for i in segments:
		var d0 := float(i) * step
		var d1 := float(i + 1) * step
		var f0 := _sample_frame(d0)
		var f1 := _sample_frame(d1)

		var p0_l: Vector3 = f0["pos"] - f0["right"] * half_w + Vector3.UP * 0.02
		var p0_r: Vector3 = f0["pos"] + f0["right"] * half_w + Vector3.UP * 0.02
		var p1_l: Vector3 = f1["pos"] - f1["right"] * half_w + Vector3.UP * 0.02
		var p1_r: Vector3 = f1["pos"] + f1["right"] * half_w + Vector3.UP * 0.02

		var v0 := d0 / 16.0
		var v1 := d1 / 16.0

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(p0_l)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1.0, v0))
		st.add_vertex(p0_r)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(p1_r)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(p0_l)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(p1_r)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, v1))
		st.add_vertex(p1_l)

	var road_mesh := MeshInstance3D.new()
	road_mesh.name = "RoadMesh"
	road_mesh.mesh = st.commit()
	road_mesh.material_override = _create_road_material()
	add_child(road_mesh)

func _create_road_material() -> StandardMaterial3D:
	const W := 128
	const H := 128
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var asphalt := Color(0.09, 0.10, 0.135, 1.0)
	var shoulder := Color(0.05, 0.06, 0.09, 1.0)
	var cyan_line := Color(0.0, 0.85, 1.0, 1.0)
	var purple_curb := Color(0.55, 0.36, 0.96, 1.0)
	var dash_line := Color(0.75, 0.82, 0.95, 0.85)

	for y in H:
		for x in W:
			var u := float(x) / float(W)
			var c := asphalt
			if u < 0.04 or u > 0.96:
				c = purple_curb if (y / 32) % 2 == 0 else shoulder
			elif (u >= 0.04 and u < 0.065) or (u > 0.935 and u <= 0.96):
				c = cyan_line
			elif absf(u - 0.5) < 0.012 and (y / 24) % 2 == 0:
				c = dash_line
			elif ((x * 11 + y * 17) % 23) == 0:
				c = Color(0.115, 0.125, 0.165, 1.0)
			img.set_pixel(x, y, c)

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.84
	mat.metallic = 0.06
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat

func _build_barriers() -> void:
	var barriers_root := StaticBody3D.new()
	barriers_root.name = "TrackBarriers"
	add_child(barriers_root)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var wall_dist := road_width * 0.5 + barrier_offset_extra
	var step := _track_length / float(segments)

	for i in segments:
		var d0 := float(i) * step
		var d1 := float(i + 1) * step
		var f0 := _sample_frame(d0)
		var f1 := _sample_frame(d1)

		for side in [-1.0, 1.0]:
			var p0: Vector3 = f0["pos"] + f0["right"] * (wall_dist * side)
			var p1: Vector3 = f1["pos"] + f1["right"] * (wall_dist * side)
			var seg_vec := p1 - p0
			var seg_len := seg_vec.length()
			if seg_len < 0.1:
				continue

			# Solid BoxShape3D collider prevents high-speed tunneling
			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.9, barrier_height, seg_len + 0.35)
			col.shape = box
			var mid := (p0 + p1) * 0.5 + Vector3.UP * (barrier_height * 0.5)
			var dir := seg_vec.normalized()
			var col_basis := Basis.looking_at(-dir, Vector3.UP)
			col.transform = Transform3D(col_basis, mid)
			barriers_root.add_child(col)

			# Visual inner-facing barrier ribbon
			var b0 := p0
			var b1 := p1
			var t0 := p0 + Vector3.UP * barrier_height
			var t1 := p1 + Vector3.UP * barrier_height
			var n: Vector3 = -f0["right"] * side

			if side > 0.0:
				_add_quad(st, b0, b1, t1, t0, n)
			else:
				_add_quad(st, b1, b0, t0, t1, n)

	var wall_mesh := MeshInstance3D.new()
	wall_mesh.name = "BarrierVisualMesh"
	wall_mesh.mesh = st.commit()

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.11, 0.18, 1.0)
	mat.metallic = 0.5
	mat.roughness = 0.45
	mat.emission_enabled = true
	mat.emission = Color(0.0, 0.65, 1.0, 1.0)
	mat.emission_energy_multiplier = 0.45
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall_mesh.material_override = mat
	barriers_root.add_child(wall_mesh)

func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_normal(n)
	st.add_vertex(c)

	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(c)
	st.set_normal(n)
	st.add_vertex(d)

func _build_start_finish_gantry() -> void:
	var f := _sample_frame(0.0)
	var gantry := Node3D.new()
	gantry.name = "StartFinishGantry"
	var basis := Basis.looking_at(-f["fwd"], Vector3.UP)
	gantry.transform = Transform3D(basis, f["pos"])
	add_child(gantry)

	var gantry_mat := StandardMaterial3D.new()
	gantry_mat.albedo_color = Color(0.06, 0.07, 0.13, 1.0)
	gantry_mat.emission_enabled = true
	gantry_mat.emission = Color(0.55, 0.36, 0.96, 1.0)
	gantry_mat.emission_energy_multiplier = 1.6

	var span := road_width + 3.2
	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(1.2, 8.2, 1.4)
		pm.material = gantry_mat
		pillar.mesh = pm
		pillar.position = Vector3(side * span * 0.5, 4.1, 0.0)
		gantry.add_child(pillar)

	var top_beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(span + 1.4, 1.5, 1.8)
	bm.material = gantry_mat
	top_beam.mesh = bm
	top_beam.position = Vector3(0.0, 7.8, 0.0)
	gantry.add_child(top_beam)

	# Glowing checkered start strip on asphalt
	var strip_mat := StandardMaterial3D.new()
	strip_mat.albedo_color = Color(0.0, 0.92, 1.0, 1.0)
	strip_mat.emission_enabled = true
	strip_mat.emission = Color(0.0, 0.92, 1.0, 1.0)
	strip_mat.emission_energy_multiplier = 2.0

	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(road_width - 1.2, 0.03, 2.2)
	sm.material = strip_mat
	strip.mesh = sm
	strip.position = Vector3(0.0, 0.035, 0.0)
	gantry.add_child(strip)

func _build_trackside_lights_and_grandstands() -> void:
	# MultiMesh floodlight poles (single draw call for Android performance)
	var pole_count := 20
	var mm_poles := MultiMeshInstance3D.new()
	mm_poles.name = "TrackFloodlights"
	var pole_mesh := BoxMesh.new()
	pole_mesh.size = Vector3(0.45, 9.0, 0.45)
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.14, 0.16, 0.24, 1.0)
	pole_mat.emission_enabled = true
	pole_mat.emission = Color(0.0, 0.78, 1.0, 1.0)
	pole_mat.emission_energy_multiplier = 0.85
	pole_mesh.material = pole_mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pole_mesh
	mm.instance_count = pole_count
	for i in pole_count:
		var d := (float(i) / float(pole_count)) * _track_length
		var f := _sample_frame(d)
		var pos: Vector3 = f["pos"] + f["right"] * (road_width * 0.5 + 3.8) + Vector3.UP * 4.5
		var b := Basis.looking_at(-f["fwd"], Vector3.UP)
		mm.set_instance_transform(i, Transform3D(b, pos))
	mm_poles.multimesh = mm
	add_child(mm_poles)

	# 3 Tiered Grandstands + MultiMesh Spectator crowds
	var stand_offsets := [0.02 * _track_length, 0.34 * _track_length, 0.76 * _track_length]
	var stand_mat := StandardMaterial3D.new()
	stand_mat.albedo_color = Color(0.08, 0.09, 0.16, 1.0)
	stand_mat.roughness = 0.7

	var spectator_transforms: Array[Transform3D] = []
	var spectator_colors: Array[Color] = []
	var palette := [
		Color(0.0, 0.9, 1.0),
		Color(0.55, 0.36, 0.96),
		Color(1.0, 0.42, 0.17),
		Color(0.9, 0.94, 1.0),
	]

	for s_idx in stand_offsets.size():
		var f := _sample_frame(stand_offsets[s_idx])
		var stand := Node3D.new()
		stand.name = "Grandstand_%d" % s_idx
		var b := Basis.looking_at(-f["fwd"], Vector3.UP)
		var stand_pos: Vector3 = f["pos"] + f["right"] * (road_width * 0.5 + 11.5)
		stand.transform = Transform3D(b, stand_pos)
		add_child(stand)

		for tier in 3:
			var tier_mesh := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(3.2, 1.4, 34.0)
			bm.material = stand_mat
			tier_mesh.mesh = bm
			var local_pos := Vector3(float(tier) * 3.0, 0.7 + float(tier) * 1.4, 0.0)
			tier_mesh.position = local_pos
			stand.add_child(tier_mesh)

			# Populate spectators along each tier
			for k in 14:
				var z_off := -15.0 + float(k) * 2.3
				var spec_local := local_pos + Vector3(-0.4, 1.15, z_off)
				var spec_world := stand.transform * spec_local
				spectator_transforms.append(Transform3D(b, spec_world))
				spectator_colors.append(palette[(s_idx + tier + k) % palette.size()])

	# Single MultiMeshInstance3D draw call for all spectators!
	var mm_specs := MultiMeshInstance3D.new()
	mm_specs.name = "Spectators"
	var spec_mesh := CapsuleMesh.new()
	spec_mesh.radius = 0.24
	spec_mesh.height = 1.1
	var spec_mat := StandardMaterial3D.new()
	spec_mat.vertex_color_use_as_albedo = true
	spec_mat.roughness = 0.65
	spec_mesh.material = spec_mat

	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.use_colors = true
	smm.mesh = spec_mesh
	smm.instance_count = spectator_transforms.size()
	for idx in spectator_transforms.size():
		smm.set_instance_transform(idx, spectator_transforms[idx])
		smm.set_instance_color(idx, spectator_colors[idx])
	mm_specs.multimesh = smm
	add_child(mm_specs)
