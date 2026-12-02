# Godot AI 3D Level Tools

Align modular rooms by their sockets and inspect meshes that a LightmapGI bake might skip. Both tools run in your selected Godot editor and operate on the current scene, including unsaved edits.

## Install

1. Install [Godot AI v4.4.2](https://github.com/hi-godot/godot-ai/releases/tag/v4.4.2) in a Godot 4.7.2 project.
2. Download `godot-ai-3d-level-tools.zip` from the [v1.0.0 release](https://github.com/michaltomczykowski/godot-ai-3d-level-tools/releases/tag/v1.0.0). Extract it at the project root so `addons/godot_ai_3d_level_tools/plugin.cfg` exists. The adjacent SHA-256 file lets you check the archive.
3. In **Project → Project Settings → Plugins**, enable Godot AI and Godot AI 3D Level Tools. Call `custom_manage(op="list", session_id=...)` in the intended editor session.

To remove the addon, disable it in Project Settings and delete `addons/godot_ai_3d_level_tools`. Saved transform edits remain ordinary Godot scene data.

## Align a room

Open [the sample scene](examples/rooms.tscn) in your project. The moving room's socket is one unit from its origin. The fixed socket is five units from the scene origin. This call moves the room four units so the sockets coincide.

```python
custom_manage(op="invoke", params={
    "tool_name": "level_align_markers_3d",
    "params": {
        "path": "/Rooms/MovingRoom",
        "source_marker_path": "/Rooms/MovingRoom/Socket",
        "target_marker_path": "/Rooms/FixedSocket",
        "orientation": "match"
    }
})
```

`match` aligns the two marker frames. `face_to_face` turns the source half a turn about the target's local Y axis, suitable for opposing door sockets. The mover must be writable, the source must inherit its transform, and the target must be outside the mover. Linked scenes can supply read-only markers. One editor undo restores the previous transform. An already aligned mover reports `changed: false` without adding history. Add `scene_file` to guard against a different active scene.

## Inspect lightmap channels

```python
custom_manage(op="invoke", params={
    "tool_name": "level_check_lightmap_uv2",
    "params": {"path": "/Rooms", "scope": "bake_candidates", "limit": 16}
})
```

The default scope checks visible static-GI placements in the owned subtree. Use `scope="all"` to include other placements. Inspect `status`, `missing_surface_count`, `unsupported_mesh_instances`, and `findings`. A mesh can have UV2 on one surface and lack it on another. Fix the flagged surfaces in the source asset or its import settings, then audit again before baking. Procedural mesh types are handled only when the addon can determine their channels safely.

`offset` and `limit` page the findings. If you see `EDITED_SCENE_MISMATCH`, confirm the intended scene is open and repeat the scan. Use a smaller `path` if the scan exceeds its time or final verification budget. The tool reads mesh metadata and leaves mesh resources, import settings, and lightmaps untouched.

For example, the v1.0.0 test scene has a floor and a wall with two surfaces. The audit identified the wall's `Trim` surface as missing UV2. Godot's Vulkan lightmapper baked only the floor. After swapping in a repaired wall in the editor, the audit returned `clear` and the next bake included both floor and wall.

## Development

`python tools/package.py` builds the install archive from tracked addon sources. The packaged-addon workflow installs the official Godot and Godot AI releases and exercises both activation orders on Windows and Linux. [Acceptance fixture](tests/acceptance.py) · [MIT license](LICENSE)

The marker and lightmap tools originated in [upstream #1286](https://github.com/hi-godot/godot-ai/pull/1286) and [#1291](https://github.com/hi-godot/godot-ai/pull/1291).
