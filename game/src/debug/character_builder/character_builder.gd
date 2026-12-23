## Arma los personajes del juego a partir de los paquetes CC0 de Quaternius
## (ver assets/models/characters/CREDITS.md). Solo hace falta volver a correrlo para agregar
## ropa, peinados o animaciones. Los originales van en SOURCE, fuera de git.
##
## Dos pasadas, con una importación entre medio:
##   godot --headless --path game --script res://src/debug/character_builder/character_builder.gd -- textures
##   godot --headless --path game --import
##   godot --headless --path game --script res://src/debug/character_builder/character_builder.gd -- models
##
## Genera: male.scn y female.scn (esqueleto + todas las piezas) y humanoid.res (animaciones).
extends SceneTree

const SOURCE := "res://../builds/descargas/"
const BASE := "universal-base-characters/x/Universal Base Characters[Standard]/"
const BODIES := BASE + "Base Characters/Godot - UE/"
const SKIN_TEXTURES := BASE + "Base Characters/Textures/"
const HAIR := BASE + "Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/"
const OUTFITS := "modular-character-outfits-fantasy/x/Modular Character Outfits - Fantasy[Standard]/Exports/glTF (Godot-Unreal)/Outfits/"
const ANIMATIONS := [
	"ual1i/x/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb",
	"universal-animation-library-2/x/Universal Animation Library 2 [Standard]/Unreal-Godot/UAL2_Standard.glb",
]
const OUT := "res://assets/models/characters/"
const TEXTURE_SIZE := 1024

const TEXTURES := {
	"skin_male_color": SKIN_TEXTURES + "T_Superhero_Male_Ligh.png",
	"skin_male_normal": BODIES + "T_Superhero_Male_Normal.png",
	"skin_male_roughness": BODIES + "T_Superhero_Male_Roughness.png",
	"skin_female_color": SKIN_TEXTURES + "T_Superhero_Female_Light_BaseColor.png",
	"skin_female_normal": BODIES + "T_Superhero_Female_Normal.png",
	"skin_female_roughness": BODIES + "T_Superhero_Female_Roughness.png",
	"eye_color": BODIES + "T_Eye_Brown.png",
	"hair_1_color": HAIR + "T_Hair_1_BaseColor.png",
	"hair_1_normal": HAIR + "T_Hair_1_Normal.png",
	"hair_2_color": HAIR + "T_Hair_2_BaseColor.png",
	"hair_2_normal": HAIR + "T_Hair_2_Normal.png",
	"ranger_color": OUTFITS + "T_Ranger_BaseColor.png",
	"ranger_normal": OUTFITS + "T_Ranger_Normal.png",
	"ranger_orm": OUTFITS + "T_Ranger_ORM.png",
	"peasant_color": OUTFITS + "T_Peasant_BaseColor.png",
	"peasant_normal": OUTFITS + "T_Peasant_Normal.png",
	"peasant_orm": OUTFITS + "T_Peasant_ORM.png",
}
const HAIRSTYLES := {
	"Male": ["Hair_SimpleParted", "Hair_Buzzed", "Hair_Beard"],
	"Female": ["Hair_Long", "Hair_Buns", "Hair_BuzzedFemale"],
}
## Animación nueva -> trozos que la forman, en orden.
const CLIPS := {
	"idle": ["Idle_Loop"], "sword_idle": ["Sword_Idle"], "shield_idle": ["Idle_Shield_Loop"],
	"walk": ["Walk_Loop"], "jog": ["Jog_Fwd_Loop"], "sprint": ["Sprint_Loop"],
	"jump": ["Jump_Loop"], "roll": ["Roll"],
	"slash_a": ["Sword_Regular_A", "Sword_Regular_A_Rec"], "slash_b": ["Sword_Regular_B", "Sword_Regular_B_Rec"],
	"slash_c": ["Sword_Regular_C"], "chop": ["TreeChopping_Loop"],
	"jab": ["Punch_Jab"], "cross": ["Punch_Cross"], "hook": ["Melee_Hook", "Melee_Hook_Rec"],
	"shield_bash": ["Shield_OneShot"], "sword_block": ["Sword_Block"],
	"hit": ["Hit_Chest"], "knockback": ["Hit_Knockback"], "stagger": ["Idle_Shield_Break"],
	"death": ["Death01"], "get_up": ["LayToIdle"],
	"cast": ["Spell_Simple_Enter"], "cast_release": ["Spell_Simple_Shoot"], "talk": ["Idle_Talking_Loop"],
}
const LOOPS := ["idle", "sword_idle", "shield_idle", "walk", "jog", "sprint", "jump", "talk"]
const MIRRORED := ["slash_a", "slash_b", "slash_c", "cross", "hook"]   ## Versión zurda: "<nombre>_left"
const FPS := 30.0


func _initialize() -> void:
	if "textures" in OS.get_cmdline_user_args():
		_build_textures()
	if "models" in OS.get_cmdline_user_args():
		_build_model("Male")
		_build_model("Female")
		_build_animations()
	quit()


# --- Texturas -----------------------------------------------------------------

func _build_textures() -> void:
	for texture_name: String in TEXTURES:
		var image := Image.load_from_file(ProjectSettings.globalize_path(SOURCE) + TEXTURES[texture_name])
		image.convert(Image.FORMAT_RGBA8 if texture_name.begins_with("hair") and texture_name.ends_with("color") else Image.FORMAT_RGB8)
		if image.get_width() > TEXTURE_SIZE:
			image.resize(TEXTURE_SIZE, TEXTURE_SIZE, Image.INTERPOLATE_LANCZOS)
		var path := ProjectSettings.globalize_path(OUT + "textures/" + texture_name)
		if image.get_format() == Image.FORMAT_RGBA8:
			image.save_png(path + ".png")
		else:
			image.save_jpg(path + ".jpg", 0.93)


func _texture(texture_name: String) -> Texture2D:
	var path := OUT + "textures/" + texture_name
	return load(path + (".png" if ResourceLoader.exists(path + ".png") else ".jpg"))


func _material(source_name: String, sex: String) -> BaseMaterial3D:
	var key := source_name.trim_prefix("MI_").to_lower()
	if key in ["ranger", "peasant"]:
		var cloth := ORMMaterial3D.new()
		cloth.albedo_texture = _texture(key + "_color")
		cloth.orm_texture = _texture(key + "_orm")
		cloth.normal_enabled = true
		cloth.normal_texture = _texture(key + "_normal")
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED   # capucha y mangas se ven por dentro
		return cloth
	var material := StandardMaterial3D.new()
	if key.begins_with("eye"):
		material.albedo_texture = _texture("eye_color")
		material.roughness = 0.2
	elif key.begins_with("hair"):
		material.albedo_texture = _texture(key + "_color")
		material.albedo_color = Color(0.3, 0.19, 0.12)
		material.normal_enabled = true
		material.normal_texture = _texture(key + "_normal")
		material.roughness = 0.6
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		var skin := "skin_" + sex.to_lower()
		material.albedo_texture = _texture(skin + "_color")
		material.normal_enabled = true
		material.normal_texture = _texture(skin + "_normal")
		material.roughness_texture = _texture(skin + "_roughness")
	return material


# --- Modelos ------------------------------------------------------------------

func _load_scene(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	state.handle_binary_image = GLTFState.HANDLE_BINARY_DISCARD_TEXTURES
	document.append_from_file(ProjectSettings.globalize_path(SOURCE) + path, state)
	return document.generate_scene(state)


func _skeleton_of(scene: Node) -> Skeleton3D:
	return scene.find_children("*", "Skeleton3D", true, false)[0]


func _build_model(sex: String) -> void:
	var model := Node3D.new()
	model.name = sex
	var materials := {}
	var skeleton: Skeleton3D
	var sources := [OUTFITS + sex + "_Ranger.gltf", OUTFITS + sex + "_Peasant.gltf", BODIES + "Superhero_%s_FullBody.gltf" % sex]
	for style: String in HAIRSTYLES[sex]:
		sources.append(HAIR + style + ".gltf")
	for source: String in sources:
		var scene := _load_scene(source)
		if skeleton == null:   # todas las piezas usan el esqueleto del traje
			skeleton = _copy_skeleton(_skeleton_of(scene))
			model.add_child(skeleton)
			skeleton.owner = model
		for mesh_node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			var piece := String(mesh_node.name).trim_prefix(sex + "_")
			if source.contains("Hairstyles"):
				piece = source.get_file().get_basename()
			var source_material := mesh_node.mesh.surface_get_material(0).resource_name
			if not materials.has(source_material):
				materials[source_material] = _material(source_material, sex)
			var skin := _named_skin(mesh_node.skin, _skeleton_of(scene))
			if piece.to_lower().begins_with("superhero"):
				# Bajo la ropa no hace falta piel (además la atravesaría): solo cabeza y manos
				_add_piece(skeleton, "Head", _cut_mesh(mesh_node.mesh, _is_head), skin, materials[source_material])
				_add_piece(skeleton, "Face", _cut_mesh(mesh_node.mesh, _is_face), skin, materials[source_material])
				_add_piece(skeleton, "Hands", _cut_mesh(mesh_node.mesh, _is_hand), skin, materials[source_material])
			else:
				_add_piece(skeleton, piece, _cut_mesh(mesh_node.mesh, Callable()), skin, materials[source_material])
		scene.free()
	var packed := PackedScene.new()
	packed.pack(model)
	ResourceSaver.save(packed, OUT + sex.to_lower() + ".scn", ResourceSaver.FLAG_COMPRESS)
	print(sex, ": ", skeleton.get_children().map(func(n: Node) -> String: return n.name))
	model.free()


func _copy_skeleton(source: Skeleton3D) -> Skeleton3D:
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	for i in source.get_bone_count():
		skeleton.add_bone(source.get_bone_name(i))
	for i in source.get_bone_count():
		skeleton.set_bone_parent(i, source.get_bone_parent(i))
		skeleton.set_bone_rest(i, source.get_bone_rest(i))
	skeleton.reset_bone_poses()
	return skeleton


## Une cada hueso por nombre: así la pieza sirve en cualquier esqueleto del mismo tipo.
func _named_skin(source: Skin, skeleton: Skeleton3D) -> Skin:
	var skin := Skin.new()
	for i in source.get_bind_count():
		var bone_name := source.get_bind_name(i)
		if bone_name.is_empty():
			bone_name = skeleton.get_bone_name(source.get_bind_bone(i))
		skin.add_named_bind(bone_name, source.get_bind_pose(i))
	return skin


func _add_piece(skeleton: Skeleton3D, piece: String, mesh: ArrayMesh, skin: Skin, material: Material) -> void:
	if skeleton.has_node(piece):
		return
	mesh.surface_set_material(0, material)
	var node := MeshInstance3D.new()
	node.name = piece
	node.mesh = mesh
	node.skin = skin
	skeleton.add_child(node)
	node.owner = skeleton.owner
	node.skeleton = NodePath("..")


func _is_head(at: Vector3) -> bool:
	return at.y > 1.47 and absf(at.x) < 0.12


## Cabeza sin nuca ni coronilla: bajo la capucha la atravesarían.
func _is_face(at: Vector3) -> bool:
	return _is_head(at) and at.z > -0.03


func _is_hand(at: Vector3) -> bool:
	return absf(at.x) > 0.48


## Copia la malla dejando solo los triángulos cuyos vértices cumplen 'keep'.
func _cut_mesh(source: Mesh, keep: Callable) -> ArrayMesh:
	var arrays := source.surface_get_arrays(0)
	var flags := 0
	for extra in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_TEX_UV2]:
		arrays[extra] = null   # datos que nuestros materiales no usan
	if arrays[Mesh.ARRAY_BONES].size() > arrays[Mesh.ARRAY_VERTEX].size() * 4:
		flags = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	if keep.is_valid():
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, indices.size(), 3):
			if keep.call(vertices[indices[i]]) and keep.call(vertices[indices[i + 1]]) and keep.call(vertices[indices[i + 2]]):
				kept.append_array([indices[i], indices[i + 1], indices[i + 2]])
		arrays[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return mesh


# --- Animaciones --------------------------------------------------------------

func _build_animations() -> void:
	var library := AnimationLibrary.new()
	var sources := {}   # nombre original -> [Animation, Skeleton3D]
	var scenes: Array[Node] = []
	for path: String in ANIMATIONS:
		var scene := _load_scene(path)
		scenes.append(scene)
		var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
		for clip in player.get_animation_list():
			sources[String(clip)] = [player.get_animation(clip), _skeleton_of(scene)]
	var model: Node3D = load(OUT + "male.scn").instantiate()
	var target: Skeleton3D = model.get_node("Skeleton3D")
	for clip: String in CLIPS:
		var animation := _join(CLIPS[clip].map(func(n: String) -> Array: return sources[n]), target)
		animation.loop_mode = Animation.LOOP_LINEAR if clip in LOOPS else Animation.LOOP_NONE
		library.add_animation(clip, animation)
		if clip in MIRRORED:
			library.add_animation(clip + "_left", _mirror(animation, target))
	ResourceSaver.save(library, "res://assets/animations/humanoid.res", ResourceSaver.FLAG_COMPRESS)
	for clip in library.get_animation_list():
		_report(clip, library.get_animation(clip), target)
	for scene in scenes:
		scene.free()
	model.free()


## Une varios trozos en una animación con solo rotaciones (y la altura de la pelvis), para
## que cada cuerpo conserve sus proporciones.
func _join(parts: Array, target: Skeleton3D) -> Animation:
	var result := Animation.new()
	var tracks := {}
	var offset := 0.0
	for part: Array in parts:
		var source: Animation = part[0]
		var skeleton: Skeleton3D = part[1]
		var ratio := target.get_bone_global_rest(target.find_bone("pelvis")).origin.y \
				/ skeleton.get_bone_global_rest(skeleton.find_bone("pelvis")).origin.y
		for t in source.get_track_count():
			var bone := String(source.track_get_path(t).get_concatenated_subnames())
			var type := source.track_get_type(t)
			if target.find_bone(bone) == -1 or bone == "root":
				continue
			if type != Animation.TYPE_ROTATION_3D and not (type == Animation.TYPE_POSITION_3D and bone == "pelvis"):
				continue
			var key := "%s:%d" % [bone, type]
			if not tracks.has(key):
				tracks[key] = result.add_track(type)
				result.track_set_path(tracks[key], NodePath("Skeleton3D:" + bone))
			for k in source.track_get_key_count(t):
				var time := offset + source.track_get_key_time(t, k)
				if type == Animation.TYPE_ROTATION_3D:
					result.rotation_track_insert_key(tracks[key], time, source.track_get_key_value(t, k))
				else:
					result.position_track_insert_key(tracks[key], time, source.track_get_key_value(t, k) * ratio)
		offset += source.length
	result.length = offset
	return result


## Pose global de cada hueso en un instante.
func _pose(animation: Animation, skeleton: Skeleton3D, time: float) -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	for i in skeleton.get_bone_count():
		var local := skeleton.get_bone_rest(i)
		var path := NodePath("Skeleton3D:" + skeleton.get_bone_name(i))
		var rotation_track := animation.find_track(path, Animation.TYPE_ROTATION_3D)
		if rotation_track >= 0:
			local.basis = Basis(animation.rotation_track_interpolate(rotation_track, time))
		var position_track := animation.find_track(path, Animation.TYPE_POSITION_3D)
		if position_track >= 0:
			local.origin = animation.position_track_interpolate(position_track, time)
		var parent := skeleton.get_bone_parent(i)
		poses.append(poses[parent] * local if parent >= 0 else local)
	return poses


## Versión en espejo (izquierda ↔ derecha): refleja la pose global y corrige con la de reposo.
func _mirror(source: Animation, skeleton: Skeleton3D) -> Animation:
	var flip := Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3.ZERO)
	var count := skeleton.get_bone_count()
	var twins: Array[int] = []
	var fixes: Array[Basis] = []
	for i in count:
		var bone := skeleton.get_bone_name(i)
		var twin := bone
		if bone.ends_with("_l"):
			twin = bone.trim_suffix("_l") + "_r"
		elif bone.ends_with("_r"):
			twin = bone.trim_suffix("_r") + "_l"
		twins.append(skeleton.find_bone(twin))
		var reflected := (flip * skeleton.get_bone_global_rest(twins[i]) * flip).basis.orthonormalized()
		fixes.append(reflected.inverse() * skeleton.get_bone_global_rest(i).basis.orthonormalized())
	var result := Animation.new()
	result.length = source.length
	var rotation_tracks: Array[int] = []
	for i in count:
		rotation_tracks.append(result.add_track(Animation.TYPE_ROTATION_3D))
		result.track_set_path(rotation_tracks[i], NodePath("Skeleton3D:" + skeleton.get_bone_name(i)))
	var pelvis := skeleton.find_bone("pelvis")
	var position_track := result.add_track(Animation.TYPE_POSITION_3D)
	result.track_set_path(position_track, NodePath("Skeleton3D:pelvis"))
	for frame in ceili(source.length * FPS) + 1:
		var time := minf(frame / FPS, source.length)
		var poses := _pose(source, skeleton, time)
		var bases: Array[Basis] = []
		for i in count:
			bases.append((flip * poses[twins[i]] * flip).basis.orthonormalized() * fixes[i])
			var parent := skeleton.get_bone_parent(i)
			var local := bases[parent].inverse() * bases[i] if parent >= 0 else bases[i]
			result.rotation_track_insert_key(rotation_tracks[i], time, local.orthonormalized().get_rotation_quaternion())
		var root_pose := poses[skeleton.get_bone_parent(pelvis)]
		result.position_track_insert_key(position_track, time, root_pose.affine_inverse() * (flip * poses[pelvis].origin))
	return result


## Muestra cuándo se mueve más rápido cada mano: ahí está el golpe (tiempos de CharacterModel).
func _report(clip: String, animation: Animation, skeleton: Skeleton3D) -> void:
	var line := "%s (%.2f s)" % [clip, animation.length]
	for hand in ["hand_r", "hand_l"]:
		var bone := skeleton.find_bone(hand)
		var previous := _pose(animation, skeleton, 0.0)[bone]
		var speeds: Array[float] = []
		for frame in range(1, ceili(animation.length * FPS)):
			var now := _pose(animation, skeleton, frame / FPS)[bone]
			# Punta de un arma de 0,8 m en la mano
			var axis := skeleton.get_bone_global_rest(bone).basis.inverse() * Vector3(0.0, 0.0, 0.8)
			speeds.append((now * axis).distance_to(previous * axis) * FPS)
			previous = now
		var peak: float = speeds.max()
		var first := speeds.find_custom(func(v: float) -> bool: return v > peak * 0.5)
		var last := speeds.rfind_custom(func(v: float) -> bool: return v > peak * 0.5)
		line += "  %s: máx %.1f m/s en %.2f (%.2f-%.2f)" % [hand, peak, speeds.find(peak) / FPS, first / FPS, (last + 1) / FPS]
	print(line)
