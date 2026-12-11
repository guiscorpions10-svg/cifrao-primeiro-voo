"""Render de conferência do inimigo básico (Blender headless, Cycles CPU).

Uso: blender -b --factory-startup -P tools/blender/render_enemy.py
Saída: art/capturas/enemy_render.png
"""

import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
GLB = os.path.join(ROOT, "art", "models", "enemy_rig.glb")
OUT = os.path.join(ROOT, "art", "capturas", "enemy_render.png")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=GLB)

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 48
scene.render.resolution_x = 560
scene.render.resolution_y = 760
scene.render.film_transparent = False
scene.view_settings.view_transform = "Filmic"

world = bpy.data.worlds.new("W")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.055, 0.065, 0.09, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.2
scene.world = world

cam_data = bpy.data.cameras.new("Cam")
cam_data.lens = 45
cam = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam)
cam.location = (1.25, -3.7, 1.05)
cam.rotation_euler = (math.radians(86), 0, math.radians(19))
scene.camera = cam

key = bpy.data.lights.new("Key", "AREA")
key.energy = 900
key.size = 2.0
key.color = (1.0, 0.78, 0.58)
key_obj = bpy.data.objects.new("Key", key)
scene.collection.objects.link(key_obj)
key_obj.location = (2.4, -2.6, 3.0)
key_obj.rotation_euler = (math.radians(52), 0, math.radians(42))

rim = bpy.data.lights.new("Rim", "AREA")
rim.energy = 500
rim.size = 1.5
rim.color = (0.35, 0.8, 1.0)
rim_obj = bpy.data.objects.new("Rim", rim)
scene.collection.objects.link(rim_obj)
rim_obj.location = (-2.2, 1.8, 2.2)
rim_obj.rotation_euler = (math.radians(70), 0, math.radians(-140))

scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("[render] ", OUT)
