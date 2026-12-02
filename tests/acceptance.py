"""Public operations exercised by the packaged editor smoke."""
from pathlib import Path
import shutil
import time


def prepare(project):
    shutil.copytree(Path(__file__).parent / "godot", project / "tests")
    shutil.copyfile(Path(__file__).resolve().parents[1] / "examples/rooms.tscn", project / "main.tscn")


def verify(project, pinned, invoke):
    expected = {"level_align_markers_3d", "level_check_lightmap_uv2"}
    for _ in range(60):
        listing = pinned("custom_manage", {"op": "list"})
        if expected <= {tool["name"] for tool in listing.get("tools", [])}:
            break
        time.sleep(.25)
    else:
        raise AssertionError(listing)
    suite = pinned("test_run", {"suite": "marker_alignment", "verbose": True})
    assert suite.get("failed") == 0 and suite.get("passed") == 11, suite
    scene_bytes = (project / "main.tscn").read_bytes()
    audit = invoke("level_check_lightmap_uv2", {"scene_file": "res://main.tscn"})
    assert audit.get("status") == "missing_channels", audit
    assert audit["mesh_instances_checked"] == audit["missing_surface_count"] == 1, audit
    assert (project / "main.tscn").read_bytes() == scene_bytes
    ports = {"path": "/Rooms/MovingRoom", "source_marker_path": "/Rooms/MovingRoom/Socket",
             "target_marker_path": "/Rooms/FixedSocket", "scene_file": "res://main.tscn"}
    placed = invoke("level_align_markers_3d", ports)
    assert placed.get("changed") is True and placed["undoable"] is True, placed
    repeated = invoke("level_align_markers_3d", ports)
    assert repeated.get("changed") is False and repeated["undoable"] is False, repeated
    refused = invoke("level_align_markers_3d", {**ports, "scene_file": "res://other.tscn"})
    assert refused.get("error", {}).get("code") == "EDITED_SCENE_MISMATCH", refused
    saved = pinned("scene_save", {})
    assert "error" not in saved, saved
    assert (project / "main.tscn").read_bytes() != scene_bytes
    reopened = pinned("scene_open", {"path": "res://main.tscn", "force_reload": True})
    assert "error" not in reopened, reopened
    persisted = invoke("level_align_markers_3d", ports)
    assert persisted.get("changed") is False and persisted["undoable"] is False, persisted
