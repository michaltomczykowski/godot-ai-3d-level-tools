@tool
extends EditorPlugin

const Lightmap := preload("res://addons/godot_ai_3d_level_tools/lightmap.gd")
const SOURCE_PATH := "res://addons/godot_ai_3d_level_tools/plugin.cfg"
const POLL_SECONDS := 0.5

var _registry: McpToolRegistry = null
var _poll_elapsed := 0.0


func _enter_tree() -> void:
	scene_changed.connect(_on_scene_changed)
	set_process(true)
	_refresh_registry()


func _on_scene_changed(_root: Node) -> void:
	Lightmap.scene_revision += 1


func _exit_tree() -> void:
	Lightmap.scene_revision += 1
	if is_instance_valid(_registry):
		if _registry.registry_ready.is_connected(_on_registry_ready):
			_registry.registry_ready.disconnect(_on_registry_ready)
		_registry.unregister_source(SOURCE_PATH)
	_registry = null


func _process(delta: float) -> void:
	_poll_elapsed += delta
	if _poll_elapsed < POLL_SECONDS:
		return
	_poll_elapsed = 0.0
	_refresh_registry()


func _refresh_registry() -> void:
	var current := McpToolRegistry.get_instance()
	if current == _registry:
		return
	if is_instance_valid(_registry) and _registry.registry_ready.is_connected(_on_registry_ready):
		_registry.registry_ready.disconnect(_on_registry_ready)
	_registry = current
	if _registry == null:
		return
	if not _registry.registry_ready.is_connected(_on_registry_ready):
		_registry.registry_ready.connect(_on_registry_ready)
	if _registry.is_ready():
		_register_tools()


func _on_registry_ready() -> void:
	_register_tools()


func _register_tools() -> void:
	if _registry == null:
		return
	var marker := McpCustomToolSpec.new()
	marker.name = "level_align_markers_3d"
	marker.description = "Move one Node3D so its source Marker3D aligns with a target Marker3D."
	marker.script_path = "res://addons/godot_ai_3d_level_tools/marker_alignment.gd"
	marker.method = &"align"
	marker.source = "Godot AI 3D Level Tools"
	marker.source_path = SOURCE_PATH
	marker.requires_writable = true
	marker.undoable = true
	marker.params_schema = {
		"type": "object", "required": ["path", "source_marker_path", "target_marker_path"],
		"properties": {"path": {"type": "string"}, "source_marker_path": {"type": "string"},
			"target_marker_path": {"type": "string"}, "scene_file": {"type": "string"},
			"orientation": {"type": "string", "enum": ["match", "face_to_face"]}}}
	var lightmap := McpCustomToolSpec.new()
	lightmap.name = "level_check_lightmap_uv2"
	lightmap.description = "Check placed meshes for missing lightmap UV2 coordinates and normals."
	lightmap.script_path = "res://addons/godot_ai_3d_level_tools/lightmap.gd"
	lightmap.method = &"check_lightmap_uv2"
	lightmap.source = marker.source
	lightmap.source_path = SOURCE_PATH
	lightmap.requires_writable = false
	lightmap.undoable = false
	lightmap.deferred = true
	lightmap.timeout_ms = 30000
	lightmap.params_schema = {
		"type": "object", "properties": {"path": {"type": "string"}, "scene_file": {"type": "string"},
			"scope": {"type": "string", "enum": ["bake_candidates", "all"]},
			"offset": {"type": "integer", "minimum": 0}, "limit": {"type": "integer", "minimum": 1, "maximum": 200}}}
	var specs: Array[McpCustomToolSpec] = [marker, lightmap]
	if not _registry.batch_register(specs):
		push_error("Could not register Godot AI 3D Level Tools")
