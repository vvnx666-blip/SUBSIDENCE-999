"""Build hero props for SUBSIDENCE 999 and export FBX + preview renders.
Run: blender --background --python assets/blender/build_hero_props.py
"""
import math
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[2]
TEX = ROOT / "assets" / "textures"
OUT = ROOT / "assets" / "meshes"
PREV = ROOT / "assets" / "previews"
OUT.mkdir(parents=True, exist_ok=True)
PREV.mkdir(parents=True, exist_ok=True)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, folder, rough=0.55, metal=0.0):
    color_path = TEX / folder / "Color.jpg"
    normal_path = TEX / folder / "Normal.jpg"
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if color_path.exists():
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(color_path))
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if normal_path.exists():
        ntex = nt.nodes.new("ShaderNodeTexImage")
        ntex.image = bpy.data.images.load(str(normal_path))
        ntex.image.colorspace_settings.name = "Non-Color"
        nrm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(ntex.outputs["Color"], nrm.inputs["Color"])
        nt.links.new(nrm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def assign(obj, material):
    obj.data.materials.clear()
    obj.data.materials.append(material)


def cube(name, loc, scale, material):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    assign(obj, material)
    return obj


def bevel(obj, width=0.02):
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = 2
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier="Bevel")


def export_named(names, path: Path):
    bpy.ops.object.select_all(action="DESELECT")
    for name in names:
        obj = bpy.data.objects.get(name)
        if obj:
            obj.select_set(True)
    bpy.ops.export_scene.fbx(
        filepath=str(path),
        use_selection=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        path_mode="COPY",
        embed_textures=True,
    )


def render_preview(path: Path):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.filepath = str(path)
    scene.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)


def setup_stage():
    world = bpy.data.worlds.new("World")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.015, 0.016, 0.018, 1)
    bg.inputs[1].default_value = 0.35

    bpy.ops.object.light_add(type="AREA", location=(2.5, -2.2, 3.4))
    key = bpy.context.active_object
    key.data.energy = 280
    key.data.size = 2.4
    key.data.color = (0.85, 0.9, 1.0)

    bpy.ops.object.light_add(type="AREA", location=(-2.8, 1.5, 1.6))
    fill = bpy.context.active_object
    fill.data.energy = 70
    fill.data.size = 3
    fill.data.color = (1.0, 0.72, 0.45)

    bpy.ops.mesh.primitive_plane_add(size=8, location=(0, 0, 0))
    ground = bpy.context.active_object
    assign(ground, make_mat("Ground", "Concrete034", 0.85, 0.0))

    bpy.ops.object.camera_add(location=(3.2, -3.5, 2.0), rotation=(math.radians(72), 0, math.radians(42)))
    bpy.context.scene.camera = bpy.context.active_object


def build_door():
    reset()
    setup_stage()
    steel = make_mat("Steel", "Metal032", 0.36, 0.9)
    rust = make_mat("Painted", "PaintedMetal006", 0.58, 0.4)
    door = cube("ElevatorDoor", (0, 0, 1.35), (0.9, 0.06, 1.35), steel)
    bevel(door, 0.015)
    frame = cube("DoorFrame", (0, 0.04, 1.35), (1.02, 0.04, 1.48), rust)
    bevel(frame, 0.02)
    cube("VisionSlit", (0.28, -0.07, 1.85), (0.18, 0.015, 0.28), steel)
    cube("KickPlate", (0, -0.07, 0.22), (0.86, 0.015, 0.18), rust)
    export_named(["ElevatorDoor", "DoorFrame", "VisionSlit", "KickPlate"], OUT / "ElevatorDoor.fbx")
    render_preview(PREV / "elevator-door.png")


def build_crate():
    reset()
    setup_stage()
    wood = make_mat("Wood", "WoodFloor051", 0.68, 0.0)
    metal = make_mat("Band", "Metal032", 0.4, 0.85)
    body = cube("Crate", (0, 0, 0.45), (0.55, 0.42, 0.45), wood)
    bevel(body, 0.02)
    cube("BandLow", (0, 0, 0.14), (0.57, 0.44, 0.03), metal)
    cube("BandHigh", (0, 0, 0.76), (0.57, 0.44, 0.03), metal)
    export_named(["Crate", "BandLow", "BandHigh"], OUT / "SupplyCrate.fbx")
    render_preview(PREV / "supply-crate.png")


def build_lamp():
    reset()
    setup_stage()
    metal = make_mat("LampMetal", "Metal032", 0.32, 0.8)
    housing = cube("LampHousing", (0, 0, 1.6), (0.7, 0.12, 0.06), metal)
    bevel(housing, 0.01)
    cube("Tube", (0, 0, 1.52), (0.62, 0.05, 0.035), metal)
    export_named(["LampHousing", "Tube"], OUT / "FluorescentLamp.fbx")
    render_preview(PREV / "fluorescent-lamp.png")


def build_debris():
    reset()
    setup_stage()
    concrete = make_mat("Debris", "Concrete034", 0.86, 0.0)
    a = cube("ChunkA", (0, 0, 0.18), (0.45, 0.32, 0.18), concrete)
    a.rotation_euler = (0.2, 0.1, 0.4)
    b = cube("ChunkB", (0.4, -0.15, 0.12), (0.28, 0.22, 0.12), concrete)
    b.rotation_euler = (0.1, 0.3, -0.5)
    c = cube("Rebar", (0.1, 0.2, 0.22), (0.02, 0.02, 0.55), concrete)
    c.rotation_euler = (1.1, 0.2, 0.3)
    for obj in (a, b, c):
        bevel(obj, 0.008)
    export_named(["ChunkA", "ChunkB", "Rebar"], OUT / "DebrisCluster.fbx")
    render_preview(PREV / "debris-cluster.png")


def main():
    build_door()
    build_crate()
    build_lamp()
    build_debris()
    print("Hero props exported to", OUT)


if __name__ == "__main__":
    main()
