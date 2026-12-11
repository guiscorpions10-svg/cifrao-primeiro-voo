"""Gera os primeiros modelos reais do Projeto Cifrão em Blender headless.

Uso:
  blender -b -P tools/blender/build_models.py

Saída: art/models/*.glb (glTF binário, metros, Z-up convertido pelo exporter).
Peças com nomes separados (Peito, Elmo, Braco_E...) para o Godot animar a
montagem peça por peça em cima do modelo real.
"""

import math
import os

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art", "models")
os.makedirs(OUT, exist_ok=True)


# ----------------------------------------------------------------- utilidades

def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.curves):
        for item in list(block):
            if item.users == 0:
                block.remove(item)


def mat(name, color, metallic=0.4, rough=0.5, emission=None, strength=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = strength
    return m


def finish(ob, material, bevel=0.012, smooth=False, segments=2):
    ob.data.materials.append(material)
    if bevel > 0:
        mod = ob.modifiers.new("bev", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(35)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=mod.name)
    if smooth:
        for poly in ob.data.polygons:
            poly.use_smooth = True
    return ob


def box(name, size, loc, material, rot=(0, 0, 0), bevel=0.012, segments=2):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = (size[0], size[1], size[2])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if any(rot):
        ob.rotation_euler = rot
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    return finish(ob, material, bevel, False, segments)


def cyl(name, radius, depth, loc, material, rot=(0, 0, 0), verts=20, smooth=True):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc)
    ob = bpy.context.active_object
    ob.name = name
    if any(rot):
        ob.rotation_euler = rot
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    return finish(ob, material, 0.006, smooth)


def sphere(name, radius, loc, material, scale=(1, 1, 1), smooth=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=radius, location=loc)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(ob, material, 0.0, smooth)


def export(names, filename):
    bpy.ops.object.select_all(action="DESELECT")
    for n in names:
        ob = bpy.data.objects.get(n)
        if ob:
            ob.select_set(True)
    path = os.path.join(OUT, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
    )
    size = os.path.getsize(path)
    print(f"[models] {filename}: {size/1024:.0f} kB")


# ----------------------------------------------------------------- armadura

def build_armor(tag, color, accent, chest_scale=1.0, cowl=False, cape=False):
    clear()
    plate = mat(f"placa_{tag}", color, 0.75, 0.42)
    dark = mat(f"escuro_{tag}", tuple(c * 0.45 for c in color), 0.55, 0.62)
    glow = mat(f"visor_{tag}", accent, 0.2, 0.3, emission=accent, strength=6.0)

    parts = []
    # quadril / abdômen / peitoral
    parts.append(box("Quadril", (0.36, 0.26, 0.22), (0, 0, 0.97), dark))
    parts.append(box("Abdomen", (0.40, 0.27, 0.20), (0, 0, 1.12), dark))
    parts.append(box("Peito", (0.52 * chest_scale, 0.30 * chest_scale, 0.44), (0, 0, 1.36), plate, bevel=0.03, segments=3))
    parts.append(box("PeitoralTopo", (0.56 * chest_scale, 0.32 * chest_scale, 0.12), (0, 0, 1.57), plate, bevel=0.02))
    parts.append(box("Nucleo", (0.13, 0.04, 0.13), (0, -0.155 * chest_scale, 1.37), glow, bevel=0.008))
    parts.append(box("Mochila", (0.34, 0.18, 0.34), (0, 0.22, 1.36), dark, bevel=0.02))
    if cape:
        cape_ob = box("Capa", (0.52, 0.04, 0.95), (0, 0.30, 1.10), dark, bevel=0.01)
        cape_ob.rotation_euler = (math.radians(-8), 0, 0)
        parts.append(cape_ob)
    if cowl:
        parts.append(box("Carenagem", (0.30, 0.22, 0.16), (0, 0.19, 1.14), mat("laranja_cortador", (0.72, 0.24, 0.03), 0.3, 0.55), bevel=0.02))

    # braços + ombros
    for side, suffix in ((1, "E"), (-1, "D")):
        parts.append(sphere(f"Ombro_{suffix}", 0.135 * chest_scale, (0.33 * chest_scale * side, 0, 1.55), plate, scale=(1.1, 1.0, 0.9)))
        parts.append(cyl(f"Braco_{suffix}", 0.072, 0.34, (0.40 * chest_scale * side, 0, 1.30), plate))
        parts.append(cyl(f"Antebraco_{suffix}", 0.066, 0.32, (0.42 * chest_scale * side, 0, 0.99), dark))
        parts.append(box(f"Mao_{suffix}", (0.11, 0.13, 0.10), (0.42 * chest_scale * side, -0.01, 0.80), dark, bevel=0.015))
        parts.append(cyl(f"Propulsor_{suffix}", 0.048, 0.11, (0.42 * chest_scale * side, -0.02, 0.72), dark, verts=14))

    # pernas
    for side, suffix in ((1, "E"), (-1, "D")):
        parts.append(cyl(f"Coxa_{suffix}", 0.105, 0.42, (0.145 * side, 0, 0.70), plate))
        parts.append(cyl(f"Canela_{suffix}", 0.085, 0.42, (0.145 * side, 0, 0.30), dark))
        parts.append(box(f"Bota_{suffix}", (0.17, 0.30, 0.14), (0.145 * side, -0.03, 0.07), dark, bevel=0.02))

    # pescoço e elmo
    parts.append(cyl("Pescoco", 0.07, 0.12, (0, 0, 1.62), dark, verts=14))
    parts.append(sphere("Elmo", 0.16, (0, 0, 1.72), plate, scale=(1.0, 1.05, 1.08)))
    parts.append(box("Mandibula", (0.19, 0.21, 0.13), (0, -0.01, 1.64), dark, bevel=0.02))
    parts.append(box("Visor", (0.245, 0.06, 0.07), (0, -0.155, 1.725), glow, bevel=0.008))

    names = [p.name for p in parts]
    export(names, f"armor_{tag}.glb")


# ----------------------------------------------------------------- inimigo

def build_enemy():
    clear()
    plate = mat("inimigo_placa", (0.035, 0.038, 0.045), 0.65, 0.40)
    dark = mat("inimigo_escuro", (0.018, 0.020, 0.025), 0.45, 0.55)
    glow = mat("inimigo_visor", (0.10, 0.80, 1.0), 0.2, 0.25, emission=(0.10, 0.85, 1.0), strength=7.0)

    parts = []
    parts.append(box("Peito", (0.40, 0.25, 0.40), (0, 0, 1.30), plate, bevel=0.03, segments=3))
    parts.append(box("Abdomen", (0.32, 0.22, 0.18), (0, 0, 1.05), dark))
    parts.append(box("Quadril", (0.30, 0.22, 0.18), (0, 0, 0.92), dark))
    for side, suffix in ((1, "E"), (-1, "D")):
        parts.append(box(f"Ombro_{suffix}", (0.16, 0.22, 0.10), (0.30 * side, 0, 1.47), plate, bevel=0.02))
        parts.append(cyl(f"Braco_{suffix}", 0.062, 0.32, (0.34 * side, 0, 1.24), plate))
        parts.append(cyl(f"Antebraco_{suffix}", 0.058, 0.30, (0.36 * side, -0.02, 0.95), dark))
        parts.append(cyl(f"Coxa_{suffix}", 0.088, 0.44, (0.125 * side, 0, 0.66), plate))
        parts.append(cyl(f"Canela_{suffix}", 0.072, 0.40, (0.125 * side, 0, 0.26), dark))
        parts.append(box(f"Bota_{suffix}", (0.15, 0.28, 0.13), (0.125 * side, -0.03, 0.065), dark, bevel=0.02))
    parts.append(cyl("Pescoco", 0.055, 0.10, (0, 0, 1.52), dark, verts=12))
    parts.append(sphere("Elmo", 0.135, (0, 0, 1.60), plate, scale=(1.0, 1.05, 1.1)))
    parts.append(box("Visor", (0.20, 0.05, 0.05), (0, -0.125, 1.61), glow, bevel=0.006))
    parts.append(box("Fuzil", (0.07, 0.52, 0.09), (0.26, -0.20, 1.13), dark, bevel=0.012))
    parts.append(box("Carregador", (0.05, 0.10, 0.16), (0.26, -0.10, 1.03), dark, bevel=0.01))

    names = [p.name for p in parts]
    export(names, "enemy_basic.glb")


# ----------------------------------------------------------------- cenário

def build_car():
    clear()
    body = mat("carro_lata", (0.22, 0.24, 0.26), 0.85, 0.35)
    glass = mat("carro_vidro", (0.05, 0.07, 0.09), 0.4, 0.15)
    rubber = mat("carro_pneu", (0.03, 0.03, 0.035), 0.0, 0.9)
    light = mat("carro_farol", (1.0, 0.92, 0.75), 0.2, 0.25, emission=(1.0, 0.9, 0.7), strength=4.0)
    parts = [
        box("Carroceria", (1.78, 4.20, 0.70), (0, 0, 0.66), body, bevel=0.06, segments=3),
        box("Cabine", (1.62, 1.95, 0.58), (0, -0.10, 1.24), glass, bevel=0.05, segments=3),
        box("ParaChoque", (1.80, 0.18, 0.22), (0, -2.10, 0.55), body, bevel=0.03),
        box("Farol_E", (0.34, 0.06, 0.14), (0.55, -2.08, 0.82), light, bevel=0.01),
        box("Farol_D", (0.34, 0.06, 0.14), (-0.55, -2.08, 0.82), light, bevel=0.01),
    ]
    for x in (-0.86, 0.86):
        for y in (-1.42, 1.42):
            parts.append(cyl(f"Pneu_{'E' if x > 0 else 'D'}{'F' if y < 0 else 'T'}", 0.33, 0.22,
                             (x, y, 0.36), rubber, rot=(0, math.radians(90), 0), verts=18))
    export([p.name for p in parts], "car.glb")


def build_street_props():
    clear()
    metal = mat("poste_metal", (0.20, 0.21, 0.22), 0.75, 0.45)
    lamp = mat("poste_lampada", (1.0, 0.86, 0.60), 0.2, 0.3, emission=(1.0, 0.86, 0.6), strength=6.0)
    parts = [
        cyl("Poste", 0.09, 7.0, (0, 0, 3.5), metal, verts=16),
        box("Bracо", (1.5, 0.10, 0.10), (0.70, 0, 6.90), metal, bevel=0.008),
        box("Lampada", (0.46, 0.26, 0.12), (1.36, 0, 6.82), lamp, bevel=0.02),
    ]
    export([p.name for p in parts], "pole.glb")

    # cabo com barriga, como curva convertida em malha
    clear()
    cable_mat = mat("cabo_aco", (0.045, 0.045, 0.05), 0.5, 0.55)
    bpy.ops.curve.primitive_bezier_curve_add(location=(0, 0, 0))
    curve = bpy.context.active_object
    curve.name = "Cabo"
    curve.data.bevel_depth = 0.022
    curve.data.bevel_resolution = 3
    pts = curve.data.splines[0].bezier_points
    pts[0].co = Vector((-6.0, 0.0, 8.4))
    pts[1].co = Vector((6.0, 0.0, 8.4))
    pts[0].handle_right = Vector((-2.2, 0.0, 7.2))
    pts[0].handle_left = Vector((-9.8, 0.0, 8.4))
    pts[1].handle_left = Vector((2.2, 0.0, 7.2))
    pts[1].handle_right = Vector((9.8, 0.0, 8.4))
    bpy.ops.object.convert(target="MESH")
    cable = bpy.context.active_object
    finish(cable, cable_mat, 0.0, True)
    export(["Cabo"], "cable.glb")


if __name__ == "__main__":
    build_armor("furtivo", (0.10, 0.11, 0.13), (0.22, 0.86, 1.0))
    build_armor("pesado", (0.34, 0.35, 0.37), (1.0, 0.62, 0.18), chest_scale=1.20)
    build_armor("agil", (0.26, 0.28, 0.31), (1.0, 0.45, 0.10), chest_scale=0.95, cowl=True)
    build_enemy()
    build_car()
    build_street_props()
    print("[models] pronto")
