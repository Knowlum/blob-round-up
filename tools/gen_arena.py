import json
import math
from pathlib import Path

INNER_DIAMETER = 60
WALL_THICKNESS = 2
WALL_HEIGHT = 6
SEGMENTS = 24
DOOR_ANGLES_DEG = [270, 30, 150]

YOGURT = [0.89, 0.77, 0.64]
BOWL = [0.88, 0.79, 0.68]
BOWL_RIM = [0.88, 0.8, 0.7]
BOWL_OUTSIDE = [0.82, 0.74, 0.64]
DOOR = [0.95, 0.55, 0.20]
FRAME = [0.48, 0.38, 0.62]
SPAWN = [1.0, 1.0, 1.0]

IDENTITY = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
UPRIGHT = [[0, -1, 0], [1, 0, 0], [0, 0, 1]]

VISUAL = {"CanCollide": False, "CanQuery": False, "CanTouch": False}


def r(v):
    return round(v, 4)


def cframe(pos, rot=IDENTITY):
    return {"CFrame": {"position": [r(p) for p in pos], "orientation": [[r(x) for x in row] for row in rot]}}


def yaw(angle_rad):
    c, s = math.cos(angle_rad), math.sin(angle_rad)
    tx, tz = -s, c
    zx, zz = -c, -s
    return [[tx, 0, zx], [0, 1, 0], [tz, 0, zz]]


def part(name, size, pos, color, rot=IDENTITY, material="SmoothPlastic", shape=None, children=None, **extra):
    props = {
        "Anchored": True,
        "Size": [r(v) for v in size],
        "CFrame": cframe(pos, rot),
        "Color": color,
        "Material": material,
        "TopSurface": "Smooth",
        "BottomSurface": "Smooth",
    }
    if shape:
        props["Shape"] = shape
    props.update(extra)
    node = {"name": name, "className": "Part", "properties": props}
    if children:
        node["children"] = children
    return node


def model(name, children):
    return {"name": name, "className": "Model", "children": children}


def bowl(radius):
    ring_r = radius + WALL_THICKNESS / 2
    outer_r = radius + WALL_THICKNESS
    seg_len = 2 * outer_r * math.sin(math.pi / SEGMENTS) + 0.2
    door_indices = [round(angle / (360 / SEGMENTS)) % SEGMENTS for angle in DOOR_ANGLES_DEG]

    floor_d = INNER_DIAMETER + 2 * WALL_THICKNESS
    floor = part("Floor", [1, floor_d, floor_d], [0, -0.5, 0], YOGURT, UPRIGHT, shape="Cylinder")
    base = part("BowlBase", [2.5, floor_d + 1.2, floor_d + 1.2], [0, -2.25, 0], BOWL_OUTSIDE, UPRIGHT, shape="Cylinder", **VISUAL)
    foot = part("BowlFoot", [2, floor_d - 10, floor_d - 10], [0, -4.4, 0], BOWL_OUTSIDE, UPRIGHT, shape="Cylinder", **VISUAL)

    walls = []
    rim = []
    for i in range(SEGMENTS):
        if i in door_indices:
            continue
        a = math.radians(i * 360 / SEGMENTS)
        pos = [ring_r * math.cos(a), WALL_HEIGHT / 2, ring_r * math.sin(a)]
        walls.append(part(f"Wall{i:02d}", [seg_len, WALL_HEIGHT, WALL_THICKNESS], pos, BOWL, yaw(a)))
        rim_r = ring_r + 0.15
        rim.append(part(f"Rim{i:02d}", [seg_len + 0.1, 0.6, WALL_THICKNESS + 0.7], [rim_r * math.cos(a), WALL_HEIGHT + 0.3, rim_r * math.sin(a)], BOWL_RIM, yaw(a), **VISUAL))
        out_r = outer_r + 0.35
        rim.append(part(f"Outside{i:02d}", [seg_len + 0.2, WALL_HEIGHT + 2.6, 0.7], [out_r * math.cos(a), (WALL_HEIGHT - 2.6) / 2, out_r * math.sin(a)], BOWL_OUTSIDE, yaw(a), **VISUAL))

    post_h = WALL_HEIGHT + 2
    half = seg_len / 2
    plate_w = (seg_len - 1.2) / 2 - 0.05

    def door(name, index):
        a = math.radians(index * 360 / SEGMENTS)
        rot = yaw(a)
        tangent = [-math.sin(a), 0, math.cos(a)]
        center = [ring_r * math.cos(a), 0, ring_r * math.sin(a)]

        def at(offset_t, y):
            return [center[0] + tangent[0] * offset_t, y, center[2] + tangent[2] * offset_t]

        return model(name, [
            part("PostLeft", [1.2, post_h, WALL_THICKNESS + 0.4], at(-half, post_h / 2), FRAME, rot),
            part("PostRight", [1.2, post_h, WALL_THICKNESS + 0.4], at(half, post_h / 2), FRAME, rot),
            part("Lintel", [seg_len + 1.2, 1.2, WALL_THICKNESS + 0.4], at(0, post_h - 0.6), FRAME, rot),
            part("PanelLeft", [plate_w, post_h - 1.2, WALL_THICKNESS * 0.5], at(-plate_w / 2 - 0.025, (post_h - 1.2) / 2), DOOR, rot),
            part("PanelRight", [plate_w, post_h - 1.2, WALL_THICKNESS * 0.5], at(plate_w / 2 + 0.025, (post_h - 1.2) / 2), DOOR, rot),
        ])

    doors = model("Doors", [door(f"Door{n + 1}", index) for n, index in enumerate(door_indices)])

    back_r = outer_r - 0.15
    back_h = post_h - 1
    for n, index in enumerate(door_indices):
        a = math.radians(index * 360 / SEGMENTS)
        rim.append(part(f"DoorBack{n + 1}", [seg_len, back_h, 0.6], [back_r * math.cos(a), back_h / 2, back_r * math.sin(a)], BOWL, yaw(a)))

    return floor, model("Bowl", [base, foot] + rim), model("Walls", walls), doors


def build():
    radius = INNER_DIAMETER / 2
    floor, bowl_model, walls, doors = bowl(radius)

    spawn = {
        "name": "SpawnLocation",
        "className": "SpawnLocation",
        "properties": {
            "Anchored": True,
            "CanCollide": False,
            "Size": [8, 0.2, 8],
            "CFrame": cframe([0, 0.1, 10]),
            "Color": SPAWN,
            "Material": "SmoothPlastic",
            "Transparency": 1,
            "TopSurface": "Smooth",
            "BottomSurface": "Smooth",
            "Neutral": True,
            "Duration": 0,
        },
    }

    return {
        "className": "Model",
        "children": [
            floor,
            bowl_model,
            walls,
            doors,
            spawn,
        ],
    }


if __name__ == "__main__":
    out = Path(__file__).resolve().parent.parent / "src" / "workspace" / "Arena.model.json"
    out.write_text(json.dumps(build(), indent=2) + "\n", encoding="utf-8")
    print(f"wrote {out}")
