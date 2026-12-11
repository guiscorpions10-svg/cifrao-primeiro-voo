"""Rig + animações do Leo e do inimigo básico (Blender headless).

Uso:
  blender -b --factory-startup -P tools/blender/build_rigs.py

Gera art/models/leo_<estilo>_rig.glb e enemy_rig.glb, com esqueleto humano
(Hips, Spine, Chest, Head, braços, pernas) e uma animação por NLA track:
  Leo: idle, walk, run, takeoff, fly_fast, hover, land, equip
  Inimigo: idle, walk, aim, shoot, die

O peso é rígido por peça (cada chapa 100% num osso): é armadura, não pele.
"""

import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from build_models import box, cyl, clear, export, mat, sphere  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "art", "models")
os.makedirs(OUT, exist_ok=True)

FPS = 24

# osso: (head, tail, parent)
BONES = {
    "Hips": ((0, 0, 0.95), (0, 0, 1.12), None),
    "Spine": ((0, 0, 1.12), (0, 0, 1.32), "Hips"),
    "Chest": ((0, 0, 1.32), (0, 0, 1.56), "Spine"),
    "Head": ((0, 0, 1.60), (0, 0, 1.86), "Chest"),
    "UpperArm.L": ((0.38, 0, 1.46), (0.41, 0, 1.16), "Chest"),
    "LowerArm.L": ((0.41, 0, 1.16), (0.42, 0, 0.88), "UpperArm.L"),
    "Hand.L": ((0.42, 0, 0.88), (0.42, 0, 0.74), "LowerArm.L"),
    "UpperArm.R": ((-0.38, 0, 1.46), (-0.41, 0, 1.16), "Chest"),
    "LowerArm.R": ((-0.41, 0, 1.16), (-0.42, 0, 0.88), "UpperArm.R"),
    "Hand.R": ((-0.42, 0, 0.88), (-0.42, 0, 0.74), "LowerArm.R"),
    "UpperLeg.L": ((0.145, 0, 0.92), (0.145, 0, 0.50), "Hips"),
    "LowerLeg.L": ((0.145, 0, 0.50), (0.145, 0, 0.12), "UpperLeg.L"),
    "Foot.L": ((0.145, 0, 0.12), (0.145, -0.20, 0.06), "LowerLeg.L"),
    "UpperLeg.R": ((-0.145, 0, 0.92), (-0.145, 0, 0.50), "Hips"),
    "LowerLeg.R": ((-0.145, 0, 0.50), (-0.145, 0, 0.12), "UpperLeg.R"),
    "Foot.R": ((-0.145, 0, 0.12), (-0.145, -0.20, 0.06), "LowerLeg.R"),
}


def build_armature(name="Rig"):
    arm_data = bpy.data.armatures.new(name)
    arm_obj = bpy.data.objects.new(name, arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    arm_obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    created = {}
    for bone_name, (head, tail, parent) in BONES.items():
        eb = arm_data.edit_bones.new(bone_name)
        eb.head = head
        eb.tail = tail
        created[bone_name] = eb
        if parent:
            eb.parent = created[parent]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"
    return arm_obj


def bind(ob, arm_obj, bone_name):
    vg = ob.vertex_groups.new(name=bone_name)
    vg.add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = arm_obj
    ob.parent = arm_obj


# ----------------------------------------------------------------- Leo

def build_leo(tag, color, accent, chest_scale=1.0, cowl=False):
    clear()
    plate = mat(f"placa_{tag}", color, 0.75, 0.42)
    dark = mat(f"escuro_{tag}", tuple(c * 0.45 for c in color), 0.55, 0.62)
    glow = mat(f"visor_{tag}", accent, 0.2, 0.3, emission=accent, strength=6.0)

    parts = []
    parts.append((box("Quadril", (0.36, 0.26, 0.22), (0, 0, 0.97), dark), "Hips"))
    parts.append((box("Abdomen", (0.40, 0.27, 0.20), (0, 0, 1.12), dark), "Spine"))
    parts.append((box("Peito", (0.52 * chest_scale, 0.30 * chest_scale, 0.44), (0, 0, 1.36), plate, bevel=0.03, segments=3), "Chest"))
    parts.append((box("PeitoralTopo", (0.56 * chest_scale, 0.32 * chest_scale, 0.12), (0, 0, 1.57), plate, bevel=0.02), "Chest"))
    parts.append((box("Nucleo", (0.13, 0.04, 0.13), (0, -0.155 * chest_scale, 1.37), glow, bevel=0.008), "Chest"))
    parts.append((box("Mochila", (0.34, 0.18, 0.34), (0, 0.22, 1.36), dark, bevel=0.02), "Chest"))
    if cowl:
        parts.append((box("Carenagem", (0.30, 0.22, 0.16), (0, 0.19, 1.14),
                          mat("laranja_cortador", (0.72, 0.24, 0.03), 0.3, 0.55), bevel=0.02), "Spine"))

    for side, suffix in ((1, "L"), (-1, "R")):
        parts.append((sphere(f"Ombro_{suffix}", 0.135 * chest_scale, (0.33 * chest_scale * side, 0, 1.55),
                             plate, scale=(1.1, 1.0, 0.9)), "Chest"))
        parts.append((cyl(f"Braco_{suffix}", 0.072, 0.34, (0.40 * chest_scale * side, 0, 1.30), plate),
                      f"UpperArm.{suffix}"))
        parts.append((cyl(f"Antebraco_{suffix}", 0.066, 0.32, (0.42 * chest_scale * side, 0, 0.99), dark),
                      f"LowerArm.{suffix}"))
        parts.append((box(f"Mao_{suffix}", (0.11, 0.13, 0.10), (0.42 * chest_scale * side, -0.01, 0.80), dark, bevel=0.015),
                      f"Hand.{suffix}"))
        parts.append((cyl(f"Propulsor_{suffix}", 0.048, 0.10, (0.42 * chest_scale * side, -0.02, 0.73), dark, verts=14),
                      f"Hand.{suffix}"))
        parts.append((cyl(f"Coxa_{suffix}", 0.105, 0.42, (0.145 * side, 0, 0.70), plate), f"UpperLeg.{suffix}"))
        parts.append((cyl(f"Canela_{suffix}", 0.085, 0.42, (0.145 * side, 0, 0.30), dark), f"LowerLeg.{suffix}"))
        parts.append((box(f"Bota_{suffix}", (0.17, 0.30, 0.14), (0.145 * side, -0.03, 0.07), dark, bevel=0.02),
                      f"Foot.{suffix}"))

    parts.append((cyl("Pescoco", 0.07, 0.12, (0, 0, 1.62), dark, verts=14), "Head"))
    parts.append((sphere("Elmo", 0.16, (0, 0, 1.72), plate, scale=(1.0, 1.05, 1.08)), "Head"))
    parts.append((box("Mandibula", (0.19, 0.21, 0.13), (0, -0.01, 1.64), dark, bevel=0.02), "Head"))
    parts.append((box("Visor", (0.245, 0.06, 0.07), (0, -0.155, 1.725), glow, bevel=0.008), "Head"))

    arm = build_armature(f"RigLeo_{tag}")
    for ob, bone in parts:
        bind(ob, arm, bone)
    return arm, [p[0] for p in parts]


# ----------------------------------------------------------------- inimigo

def build_enemy_rig():
    clear()
    plate = mat("inimigo_placa", (0.028, 0.031, 0.038), 0.55, 0.55)
    dark = mat("inimigo_escuro", (0.018, 0.020, 0.025), 0.45, 0.55)
    glow = mat("inimigo_visor", (0.10, 0.80, 1.0), 0.2, 0.25, emission=(0.10, 0.85, 1.0), strength=7.0)

    parts = []
    parts.append((box("Peito", (0.40, 0.25, 0.40), (0, 0, 1.30), plate, bevel=0.03, segments=3), "Chest"))
    parts.append((box("Abdomen", (0.32, 0.22, 0.18), (0, 0, 1.05), dark), "Spine"))
    parts.append((box("Quadril", (0.30, 0.22, 0.18), (0, 0, 0.92), dark), "Hips"))
    for side, suffix in ((1, "L"), (-1, "R")):
        parts.append((box(f"Ombro_{suffix}", (0.16, 0.22, 0.10), (0.30 * side, 0, 1.47), plate, bevel=0.02), "Chest"))
        parts.append((cyl(f"Braco_{suffix}", 0.062, 0.32, (0.34 * side, 0, 1.24), plate), f"UpperArm.{suffix}"))
        parts.append((cyl(f"Antebraco_{suffix}", 0.058, 0.30, (0.36 * side, -0.02, 0.95), dark), f"LowerArm.{suffix}"))
        parts.append((cyl(f"Coxa_{suffix}", 0.088, 0.44, (0.125 * side, 0, 0.66), plate), f"UpperLeg.{suffix}"))
        parts.append((cyl(f"Canela_{suffix}", 0.072, 0.40, (0.125 * side, 0, 0.26), dark), f"LowerLeg.{suffix}"))
        parts.append((box(f"Bota_{suffix}", (0.15, 0.28, 0.13), (0.125 * side, -0.03, 0.065), dark, bevel=0.02),
                      f"Foot.{suffix}"))
        parts.append((cyl("Pescoco", 0.055, 0.10, (0, 0, 1.52), dark, verts=12), "Head"))
    parts.append((sphere("Elmo", 0.135, (0, 0, 1.60), plate, scale=(1.0, 1.05, 1.1)), "Head"))
    parts.append((box("Visor", (0.20, 0.05, 0.05), (0, -0.125, 1.61), glow, bevel=0.006), "Head"))

    # --- detalhe de silhueta: bisel, painéis, juntas e parafusos ---
    # placas sobrepostas no peito e nas costas (leitura de armadura, não casulo)
    parts.append((box("Peitoral", (0.30, 0.05, 0.24), (0, -0.145, 1.33), plate, bevel=0.014, segments=3), "Chest"))
    parts.append((box("PeitoralBaixo", (0.24, 0.04, 0.10), (0, -0.14, 1.16), dark, bevel=0.01), "Chest"))
    parts.append((box("Dorsal", (0.26, 0.04, 0.26), (0, 0.135, 1.32), dark, bevel=0.012), "Chest"))
    parts.append((box("Garganta", (0.13, 0.09, 0.06), (0, -0.06, 1.485), dark, bevel=0.008), "Chest"))
    for i, sx in enumerate((-0.075, 0.075)):
        parts.append((box(f"Grade_{i}", (0.05, 0.03, 0.07), (sx, -0.165, 1.30), dark, bevel=0.006), "Chest"))
    # parafusos nos cantos do peitoral
    for sx in (-0.115, 0.115):
        for sz in (1.245, 1.415):
            parts.append((cyl(f"Parafuso_{'L' if sx > 0 else 'R'}{int(sz * 1000)}", 0.012, 0.014,
                              (sx, -0.172, sz), dark, rot=(math.radians(90), 0, 0), verts=8), "Chest"))
    # moldura do visor
    parts.append((box("Moldura", (0.225, 0.03, 0.085), (0, -0.105, 1.605), dark, bevel=0.008), "Head"))
    # franja do elmo + antena
    parts.append((box("Crista", (0.035, 0.18, 0.05), (0, -0.02, 1.735), dark, bevel=0.008), "Head"))
    parts.append((cyl("Antena", 0.006, 0.16, (-0.10, 0.02, 1.72), dark, verts=6), "Head"))

    for side, suffix in ((1, "L"), (-1, "R")):
        # juntas esféricas: sem elas a peça parece manequim
        parts.append((sphere(f"JuntaOmbro_{suffix}", 0.070, (0.335 * side, 0, 1.43), dark, scale=(1, 1, 1)), f"UpperArm.{suffix}"))
        parts.append((sphere(f"JuntaCotovelo_{suffix}", 0.060, (0.355 * side, -0.01, 1.10), dark), f"LowerArm.{suffix}"))
        parts.append((sphere(f"JuntaJoelho_{suffix}", 0.076, (0.125 * side, -0.01, 0.47), dark), f"LowerLeg.{suffix}"))
        parts.append((cyl(f"AnelTornozelo_{suffix}", 0.078, 0.035, (0.125 * side, 0, 0.13), dark, verts=14), f"Foot.{suffix}"))
        # placa de coxa e de canela (bisel grosso, painel solto)
        parts.append((box(f"PlacaCoxa_{suffix}", (0.10, 0.15, 0.22), (0.125 * side, -0.06, 0.70), plate, bevel=0.016, segments=3), f"UpperLeg.{suffix}"))
        parts.append((box(f"PlacaCanela_{suffix}", (0.09, 0.13, 0.20), (0.125 * side, -0.055, 0.28), plate, bevel=0.014), f"LowerLeg.{suffix}"))
        # ombreira dupla
        parts.append((box(f"Ombreira_{suffix}", (0.19, 0.24, 0.05), (0.30 * side, 0, 1.505), plate, bevel=0.016), "Chest"))

    # fuzil: corpo, cano, mira, empunhadura e carregador
    parts.append((box("Fuzil", (0.07, 0.52, 0.09), (0.26, -0.20, 1.13), dark, bevel=0.012), "LowerArm.L"))
    parts.append((box("Carregador", (0.05, 0.10, 0.16), (0.26, -0.10, 1.03), dark, bevel=0.01), "LowerArm.L"))
    parts.append((cyl("Cano", 0.016, 0.26, (0.26, -0.55, 1.15), dark, rot=(math.radians(90), 0, 0), verts=10), "LowerArm.L"))
    parts.append((box("Mira", (0.04, 0.11, 0.045), (0.26, -0.24, 1.20), plate, bevel=0.006), "LowerArm.L"))
    parts.append((box("Empunhadura", (0.045, 0.06, 0.11), (0.26, -0.02, 1.05), dark, bevel=0.008), "LowerArm.L"))

    arm = build_armature("RigEnemy")
    for ob, bone in parts:
        bind(ob, arm, bone)
    return arm, [p[0] for p in parts]


# ----------------------------------------------------------------- animação

def new_action(arm, name, length):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = act
    bpy.context.scene.frame_start = 1
    bpy.context.scene.frame_end = length
    return act


def key_bone(arm, bone, frame, rot=None, loc=None):
    pb = arm.pose.bones[bone]
    if rot is not None:
        pb.rotation_euler = tuple(math.radians(a) for a in rot)
        pb.keyframe_insert("rotation_euler", frame=frame)
    if loc is not None:
        pb.location = loc
        pb.keyframe_insert("location", frame=frame)


def stash(arm, act, name):
    ad = arm.animation_data
    ad.action = None
    track = ad.nla_tracks.new()
    track.name = name
    track.strips.new(name, 1, act)


def clip_idle(arm, name="idle", length=61):
    act = new_action(arm, name, length)
    for f, bob, sway in ((1, 0.0, 0.0), (length // 2, -0.006, 1.6), (length, 0.0, 0.0)):
        key_bone(arm, "Hips", f, loc=(0, bob, 0))
        key_bone(arm, "Chest", f, rot=(sway, 0, sway * 0.4))
        key_bone(arm, "Head", f, rot=(-sway * 0.5, 0, 0))
        key_bone(arm, "UpperArm.L", f, rot=(sway, 0, -2.0))
        key_bone(arm, "UpperArm.R", f, rot=(-sway, 0, 2.0))
    stash(arm, act, name)


def clip_walk(arm, name="walk", length=25, swing=26.0, lean=2.0):
    act = new_action(arm, name, length)
    steps = length - 1
    for i in range(steps + 1):
        f = i + 1
        ph = (i / steps) * math.tau
        s = math.sin(ph)
        c = math.cos(ph)
        key_bone(arm, "Hips", f, loc=(0, -0.012 + abs(c) * 0.012, 0), rot=(lean, 0, s * 2.0))
        key_bone(arm, "UpperLeg.L", f, rot=(-s * swing, 0, 0))
        key_bone(arm, "UpperLeg.R", f, rot=(s * swing, 0, 0))
        key_bone(arm, "LowerLeg.L", f, rot=(max(0.0, s) * swing * 1.4, 0, 0))
        key_bone(arm, "LowerLeg.R", f, rot=(max(0.0, -s) * swing * 1.4, 0, 0))
        key_bone(arm, "Foot.L", f, rot=(-max(0.0, s) * 12.0, 0, 0))
        key_bone(arm, "Foot.R", f, rot=(-max(0.0, -s) * 12.0, 0, 0))
        key_bone(arm, "UpperArm.L", f, rot=(s * swing * 0.7, 0, -3.0))
        key_bone(arm, "UpperArm.R", f, rot=(-s * swing * 0.7, 0, 3.0))
        key_bone(arm, "LowerArm.L", f, rot=(max(0.0, -s) * 18.0, 0, 0))
        key_bone(arm, "LowerArm.R", f, rot=(max(0.0, s) * 18.0, 0, 0))
        key_bone(arm, "Chest", f, rot=(lean, 0, -s * 3.0))
        key_bone(arm, "Head", f, rot=(-lean * 0.5, 0, s * 2.0))
    stash(arm, act, name)


def clip_takeoff(arm, name="takeoff", length=21):
    act = new_action(arm, name, length)
    key_bone(arm, "Hips", 1, loc=(0, 0, 0))
    key_bone(arm, "Hips", 7, loc=(0, -0.10, 0))
    key_bone(arm, "Hips", 13, loc=(0, 0.06, 0))
    key_bone(arm, "Hips", length, loc=(0, 0.10, 0))
    for b, side in (("UpperArm.L", 1), ("UpperArm.R", -1)):
        key_bone(arm, b, 1, rot=(0, 0, 0))
        key_bone(arm, b, 9, rot=(-18, 0, 22 * side))
        key_bone(arm, b, length, rot=(-8, 0, 34 * side))
    for b in ("UpperLeg.L", "UpperLeg.R"):
        key_bone(arm, b, 1, rot=(0, 0, 0))
        key_bone(arm, b, 7, rot=(22, 0, 0))
        key_bone(arm, b, length, rot=(-6, 0, 0))
    for b in ("LowerLeg.L", "LowerLeg.R"):
        key_bone(arm, b, 7, rot=(30, 0, 0))
        key_bone(arm, b, length, rot=(8, 0, 0))
    key_bone(arm, "Chest", 1, rot=(0, 0, 0))
    key_bone(arm, "Chest", 7, rot=(10, 0, 0))
    key_bone(arm, "Chest", length, rot=(-4, 0, 0))
    stash(arm, act, name)


def clip_fly_fast(arm, name="fly_fast", length=41):
    act = new_action(arm, name, length)
    for i in (0, 20, 40):
        f = i + 1
        w = math.sin(i / 40.0 * math.tau) * 2.0
        key_bone(arm, "Hips", f, loc=(0, w * 0.004, 0))
        # braços para trás, colados no corpo
        key_bone(arm, "UpperArm.L", f, rot=(-64, 0, 10 + w))
        key_bone(arm, "UpperArm.R", f, rot=(-64, 0, -10 - w))
        key_bone(arm, "LowerArm.L", f, rot=(-12, 0, 4))
        key_bone(arm, "LowerArm.R", f, rot=(-12, 0, -4))
        key_bone(arm, "UpperLeg.L", f, rot=(4, 0, 2))
        key_bone(arm, "UpperLeg.R", f, rot=(4, 0, -2))
        key_bone(arm, "LowerLeg.L", f, rot=(6, 0, 0))
        key_bone(arm, "LowerLeg.R", f, rot=(6, 0, 0))
        key_bone(arm, "Chest", f, rot=(-6, 0, 0))
        key_bone(arm, "Head", f, rot=(10, 0, 0))
    stash(arm, act, name)


def clip_hover(arm, name="hover", length=41):
    act = new_action(arm, name, length)
    for i in (0, 20, 40):
        f = i + 1
        bob = math.sin(i / 40.0 * math.tau) * 0.012
        key_bone(arm, "Hips", f, loc=(0, bob, 0))
        # mãos abertas para os propulsores
        key_bone(arm, "UpperArm.L", f, rot=(-6, 0, 62))
        key_bone(arm, "UpperArm.R", f, rot=(-6, 0, -62))
        key_bone(arm, "LowerArm.L", f, rot=(0, 0, 18))
        key_bone(arm, "LowerArm.R", f, rot=(0, 0, -18))
        key_bone(arm, "Hand.L", f, rot=(-10, 0, 0))
        key_bone(arm, "Hand.R", f, rot=(-10, 0, 0))
        key_bone(arm, "UpperLeg.L", f, rot=(-4, 0, 3))
        key_bone(arm, "UpperLeg.R", f, rot=(-4, 0, -3))
        key_bone(arm, "LowerLeg.L", f, rot=(12, 0, 0))
        key_bone(arm, "LowerLeg.R", f, rot=(12, 0, 0))
        key_bone(arm, "Chest", f, rot=(2, 0, 0))
    stash(arm, act, name)


def clip_land(arm, name="land", length=17):
    act = new_action(arm, name, length)
    for f, bob, knee, arm_z in ((1, 0.02, 4, 20), (5, -0.13, 34, 34), (12, -0.06, 18, 26), (length, 0.0, 6, 14)):
        key_bone(arm, "Hips", f, loc=(0, bob, 0))
        key_bone(arm, "UpperLeg.L", f, rot=(knee * 0.8, 0, 4))
        key_bone(arm, "UpperLeg.R", f, rot=(knee * 0.8, 0, -4))
        key_bone(arm, "LowerLeg.L", f, rot=(knee, 0, 0))
        key_bone(arm, "LowerLeg.R", f, rot=(knee, 0, 0))
        key_bone(arm, "UpperArm.L", f, rot=(-10, 0, arm_z))
        key_bone(arm, "UpperArm.R", f, rot=(-10, 0, -arm_z))
        key_bone(arm, "Chest", f, rot=(knee * 0.25, 0, 0))
        key_bone(arm, "Head", f, rot=(-knee * 0.15, 0, 0))
    stash(arm, act, name)


def clip_equip(arm, name="equip", length=31):
    act = new_action(arm, name, length)
    for f, z in ((1, 80), (16, 30), (length, 2)):
        key_bone(arm, "UpperArm.L", f, rot=(-20, 0, z))
        key_bone(arm, "UpperArm.R", f, rot=(-20, 0, -z))
        key_bone(arm, "LowerArm.L", f, rot=(30, 0, 0))
        key_bone(arm, "LowerArm.R", f, rot=(30, 0, 0))
    key_bone(arm, "Chest", 1, rot=(-3, 0, 0))
    key_bone(arm, "Chest", 16, rot=(2, 0, 0))
    key_bone(arm, "Chest", length, rot=(0, 0, 0))
    stash(arm, act, name)


# inimigo
def clip_enemy_idle(arm):
    clip_idle(arm, "idle", 61)


def clip_enemy_walk(arm):
    clip_walk(arm, "walk", 25, 22.0, 1.0)


def clip_enemy_aim(arm):
    act = new_action(arm, "aim", 17)
    for f, lift in ((1, 0), (9, 52), (16, 58)):
        key_bone(arm, "UpperArm.L", f, rot=(-lift, 0, 12))
        key_bone(arm, "LowerArm.L", f, rot=(-lift * 0.7, 0, 0))
        key_bone(arm, "UpperArm.R", f, rot=(-lift * 0.8, 0, -6))
        key_bone(arm, "LowerArm.R", f, rot=(-lift * 0.5, 0, 0))
        key_bone(arm, "Chest", f, rot=(lift * 0.06, 0, 6))
        key_bone(arm, "Head", f, rot=(-lift * 0.05, 0, 4))
    stash(arm, act, "aim")


def clip_enemy_shoot(arm, name="shoot", length=13):
    act = new_action(arm, name, length)
    for f, kick in ((1, 0), (3, -10), (7, 4), (length, 0)):
        key_bone(arm, "UpperArm.L", f, rot=(-58 + kick, 0, 12))
        key_bone(arm, "LowerArm.L", f, rot=(-38, 0, 0))
        key_bone(arm, "Chest", f, rot=(3 + kick * 0.3, 0, 6))
        key_bone(arm, "Head", f, rot=(-2, 0, 4))
    stash(arm, act, name)


def clip_enemy_die(arm, name="die", length=29):
    act = new_action(arm, name, length)
    key_bone(arm, "Hips", 1, loc=(0, 0, 0))
    key_bone(arm, "Hips", 9, loc=(0, -0.10, 0), rot=(-14, 0, 0))
    key_bone(arm, "Hips", length, loc=(0, -0.55, 0), rot=(-78, 0, 0))
    for b, side in (("UpperArm.L", 1), ("UpperArm.R", -1)):
        key_bone(arm, b, 1, rot=(0, 0, 0))
        key_bone(arm, b, 9, rot=(-40, 0, 30 * side))
        key_bone(arm, b, length, rot=(-70, 0, 55 * side))
    for b in ("UpperLeg.L", "UpperLeg.R"):
        key_bone(arm, b, 9, rot=(20, 0, 0))
        key_bone(arm, b, length, rot=(6, 0, 0))
    for b in ("LowerLeg.L", "LowerLeg.R"):
        key_bone(arm, b, 9, rot=(30, 0, 0))
        key_bone(arm, b, length, rot=(50, 0, 0))
    key_bone(arm, "Chest", 1, rot=(0, 0, 0))
    key_bone(arm, "Chest", length, rot=(-10, 0, 0))
    key_bone(arm, "Head", 1, rot=(0, 0, 0))
    key_bone(arm, "Head", length, rot=(22, 0, 0))
    stash(arm, act, name)


def export_rig(arm, objs, filename):
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for ob in objs:
        ob.select_set(True)
    path = os.path.join(OUT, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_skins=True,
        export_yup=True,
    )
    print(f"[rig] {filename}: {os.path.getsize(path)/1024:.0f} kB")


if __name__ == "__main__":
    bpy.context.scene.render.fps = FPS

    for tag, color, accent, scale, cowl in (
        ("furtivo", (0.13, 0.14, 0.16), (0.22, 0.86, 1.0), 1.0, False),
        ("pesado", (0.34, 0.35, 0.37), (1.0, 0.62, 0.18), 1.20, False),
        ("agil", (0.26, 0.28, 0.31), (1.0, 0.45, 0.10), 0.95, True),
    ):
        arm, objs = build_leo(tag, color, accent, scale, cowl)
        clip_idle(arm)
        clip_walk(arm, "walk", 25, 26.0, 2.0)
        clip_walk(arm, "run", 19, 38.0, 8.0)
        clip_takeoff(arm)
        clip_fly_fast(arm)
        clip_hover(arm)
        clip_land(arm)
        clip_equip(arm)
        export_rig(arm, objs, f"leo_{tag}_rig.glb")

    arm, objs = build_enemy_rig()
    clip_enemy_idle(arm)
    clip_enemy_walk(arm)
    clip_enemy_aim(arm)
    clip_enemy_shoot(arm)
    clip_enemy_die(arm)
    export_rig(arm, objs, "enemy_rig.glb")
    print("[rig] pronto")
