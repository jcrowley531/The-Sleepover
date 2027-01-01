extends SceneTree
# Writes assets/materials. name: [texture, metres per tile, normal strength, extra settings]. Tile 0 = the builder lays the texture out.
func _init() -> void:
	var list := {
		floor = ["floor", 0, 1.0, {}], wood = ["wood", 0, 0.8, {}], wallpaper = ["wallpaper", 0, 0.7, {}], plaster = ["plaster", 0, 0.9, {}], siding = ["siding", 0, 0.8, {}], boards = ["boards", 0, 0.9, {}],
		cloth = ["cloth", 0, 1.0, {}], carpet = ["carpet", 0, 1.3, {}], card = ["card", 0, 0.8, {}], matte = ["matte", 0, 0.5, {}],
		skin = ["skin", 0.12, 1.0, {subsurf_scatter_enabled = true, subsurf_scatter_strength = 0.2, subsurf_scatter_skin_mode = true, metallic_specular = 0.45}],
		hair = ["hair", 0.09, 1.4, {metallic_specular = 0.6, anisotropy_enabled = true, anisotropy = 0.6}],
		flannel = ["cloth", 0.16, 1.1, {rim_enabled = true, rim = 0.35, rim_tint = 0.6}], pajama = ["cloth", 0.14, 0.9, {rim_enabled = true, rim = 0.3, rim_tint = 0.6}],
		upholstery = ["cloth", 0.3, 1.3, {rim_enabled = true, rim = 0.25, rim_tint = 0.7}], velvet = ["cloth", 0.2, 0.6, {rim_enabled = true, rim = 0.8, rim_tint = 0.8}],
		leather = ["skin", 0.3, 1.6, {metallic_specular = 0.55}]}
	for n in list:
		var i: Array = list[n]
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = load("res://assets/textures/%s.png" % i[0])
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/%s_n.png" % i[0])
		m.normal_scale = i[2]
		m.roughness_texture = load("res://assets/textures/%s_r.png" % i[0])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if i[1] > 0:
			m.uv1_triplanar = true
			m.uv1_triplanar_sharpness = 4.0
			m.uv1_scale = Vector3.ONE / i[1]
		for k in i[3]:
			m.set(k, i[3][k])
		ResourceSaver.save(m, "res://assets/materials/%s.tres" % n)
	var wet := StandardMaterial3D.new()
	wet.vertex_color_use_as_albedo = true
	wet.roughness = 0.06
	wet.metallic_specular = 0.8
	ResourceSaver.save(wet, "res://assets/materials/wet.tres")
	var s := StandardMaterial3D.new() # glow-in-the-dark rubber
	s.vertex_color_use_as_albedo = true
	s.albedo_color = Color("#6fae48")
	s.emission_enabled = true
	s.emission = Color("#3fae2a")
	s.emission_energy_multiplier = 0.08
	s.roughness = 0.2
	s.clearcoat_enabled = true
	s.clearcoat = 0.6
	s.subsurf_scatter_enabled = true
	s.subsurf_scatter_strength = 0.6
	ResourceSaver.save(s, "res://assets/materials/slime.tres")
	for n in ["gloss", "metal", "glass"]:
		var m: StandardMaterial3D = load("res://assets/materials/%s.tres" % n)
		m.roughness = {gloss = 0.28, metal = 0.4, glass = 0.06}[n]
		ResourceSaver.save(m, "res://assets/materials/%s.tres" % n)
	quit()
