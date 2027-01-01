"""Rebuild hero props with UVs and export compact mesh JSON for the Roblox runtime."""
import json
import math
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[2]
TEX = ROOT / "assets" / "textures"
OUT = ROOT / "assets" / "meshes" / "runtime"
FBX = ROOT / "assets" / "meshes"
OUT.mkdir(parents=True, exist_ok=True)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, folder, rough, metal):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    bsdf = material.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    color = TEX / folder / "Color.jpg"
    if color.exists():
        tex = material.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(color))
        material.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return material


def cube(name, loc, scale, material):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(material)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def cyl(name, loc, radius, depth, material):
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=radius, depth=depth, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(material)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def join_selected(name):
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def export_json(obj, path: Path):
    mesh = obj.data
    mesh.calc_loop_triangles()
    uv_layer = mesh.uv_layers.active.data
    verts = []
    uvs = []
    tris = []
    # Split per triangle corner so UVs stay intact.
    index = 1
    for tri in mesh.loop_triangles:
        for loop_index in tri.loops:
            loop = mesh.loops[loop_index]
            co = mesh.vertices[loop.vertex_index].co
            uv = uv_layer[loop_index].uv
            # Blender Z-up to Roblox Y-up: (x, z, -y)
            verts.extend((co.x, co.z, -co.y))
            uvs.extend((uv.x, 1.0 - uv.y))
            tris.append(index)
            index += 1
    path.write_text(json.dumps({"verts": verts, "uvs": uvs, "tris": tris}), encoding="utf-8")


def export_fbx(path: Path):
    bpy.ops.export_scene.fbx(
        filepath=str(path),
        use_selection=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        path_mode="COPY",
        embed_textures=True,
    )


def build_door():
    reset()
    steel = mat("Steel", "Metal032", 0.38, 0.85)
    painted = mat("Paint", "PaintedMetal006", 0.55, 0.35)
    glass = mat("Glass", "Metal032", 0.08, 0.1)
    parts = [
        cube("Panel", (0, 0, 1.4), (0.92, 0.05, 1.4), steel),
        cube("Inset", (0, -0.04, 1.35), (0.7, 0.02, 1.05), painted),
        cube("Kick", (0, -0.06, 0.28), (0.86, 0.02, 0.16), painted),
        cube("Slit", (0.32, -0.07, 1.9), (0.16, 0.015, 0.26), glass),
    ]
    for i, z in enumerate((0.35, 1.4, 2.45)):
        for x in (-0.78, 0.78):
            parts.append(cyl(f"Rivet{i}{x}", (x, -0.07, z), 0.035, 0.04, steel))
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    door = join_selected("ElevatorDoor")
    door.select_set(True)
    export_json(door, OUT / "ElevatorDoor.json")
    export_fbx(FBX / "ElevatorDoor.fbx")


def build_crate():
    reset()
    wood = mat("Wood", "WoodFloor051", 0.7, 0.0)
    metal = mat("Band", "Metal032", 0.4, 0.8)
    parts = [cube("Body", (0, 0, 0.48), (0.55, 0.42, 0.48), wood)]
    for z in (0.16, 0.8):
        parts.append(cube("Band", (0, 0, z), (0.58, 0.45, 0.035), metal))
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    crate = join_selected("SupplyCrate")
    crate.select_set(True)
    export_json(crate, OUT / "SupplyCrate.json")
    export_fbx(FBX / "SupplyCrate.fbx")


def build_lamp():
    reset()
    metal = mat("Lamp", "Metal032", 0.32, 0.75)
    parts = [
        cube("Housing", (0, 0, 0.08), (0.85, 0.14, 0.06), metal),
        cube("Tube", (0, 0, 0.0), (0.74, 0.05, 0.035), metal),
        cube("CapL", (-0.86, 0, 0.04), (0.04, 0.12, 0.05), metal),
        cube("CapR", (0.86, 0, 0.04), (0.04, 0.12, 0.05), metal),
    ]
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    lamp = join_selected("FluorescentLamp")
    lamp.select_set(True)
    export_json(lamp, OUT / "FluorescentLamp.json")
    export_fbx(FBX / "FluorescentLamp.fbx")


def build_debris():
    reset()
    concrete = mat("Debris", "Concrete034", 0.88, 0.0)
    a = cube("A", (0, 0, 0.16), (0.42, 0.28, 0.16), concrete)
    a.rotation_euler = (0.25, 0.1, 0.5)
    b = cube("B", (0.38, -0.12, 0.1), (0.24, 0.2, 0.1), concrete)
    b.rotation_euler = (0.1, 0.35, -0.4)
    c = cube("C", (-0.3, 0.16, 0.08), (0.18, 0.14, 0.08), concrete)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in (a, b, c):
        obj.select_set(True)
    bpy.context.view_layer.objects.active = a
    debris = join_selected("DebrisCluster")
    debris.select_set(True)
    export_json(debris, OUT / "DebrisCluster.json")
    export_fbx(FBX / "DebrisCluster.fbx")


def main():
    build_door()
    build_crate()
    build_lamp()
    build_debris()
    print("runtime meshes", OUT)


if __name__ == "__main__":
    main()
