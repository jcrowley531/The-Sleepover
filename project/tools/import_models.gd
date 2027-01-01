extends SceneTree
# Turns the .glb files from tools/sculpt.py into assets/models/*.res, with the game's materials.
#   godot --headless --script tools/import_models.gd -- FOLDER
func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://assets/models")
	for f in DirAccess.get_files_at(from):
		var d := GLTFDocument.new()
		var s := GLTFState.new()
		d.append_from_file(from + "/" + f, s)
		var root := d.generate_scene(s)
		var out := ArrayMesh.new()
		for m in root.find_children("*", "", true, false):
			if not (m is MeshInstance3D or m is ImporterMeshInstance3D):
				continue
			var me: Mesh = m.mesh if m is MeshInstance3D else m.mesh.get_mesh()
			var st := SurfaceTool.new()
			st.create_from(me, 0)
			st.commit(out)
			var n := String(m.name).get_slice("_", 0)
			out.surface_set_name(out.get_surface_count() - 1, n)
			out.surface_set_material(out.get_surface_count() - 1, load("res://assets/materials/%s.tres" % n))
		ResourceSaver.save(out, "res://assets/models/%s.res" % f.get_basename(), ResourceSaver.FLAG_COMPRESS)
		root.free()
	_scream()
	quit()


# Dad's head again, with a second pose: the jaw dropped far too low. Used for the scare.
func _scream() -> void:
	var from: ArrayMesh = load("res://assets/models/dad_head.res")
	var out := ArrayMesh.new()
	out.add_blend_shape("open")
	for i in from.get_surface_count():
		var a := from.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var w := v.duplicate()
		for k in v.size():
			var p := v[k]
			var jaw := smoothstep(-0.0625, -0.0685, p.y) * smoothstep(0.03, -0.03, p.z) * smoothstep(-0.165, -0.125, p.y)
			w[k] = p + Vector3(-p.x * 0.18, -0.06, 0.012) * jaw
			var up := smoothstep(-0.04, -0.058, p.y) * (1.0 - jaw) * smoothstep(-0.07, -0.09, p.z) * smoothstep(0.045, 0.02, absf(p.x))
			w[k].y += 0.007 * up
		var shape := []
		shape.resize(3)
		shape[0] = w
		shape[1] = a[Mesh.ARRAY_NORMAL]
		shape[2] = a[Mesh.ARRAY_TANGENT]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [shape])
		out.surface_set_material(i, from.surface_get_material(i))
	ResourceSaver.save(out, "res://assets/models/dad_scream.res", ResourceSaver.FLAG_COMPRESS)
