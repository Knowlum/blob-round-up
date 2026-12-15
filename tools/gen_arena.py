import json
import math
from pathlib import Path

INNER_DIAMETER = 60
WALL_THICKNESS = 2
WALL_HEIGHT = 6
SEGMENTS = 24
DOOR_ANGLES_DEG = [270, 30, 150]

FLOOR = [0.52, 0.74, 0.42]
WALL = [0.88, 0.82, 0.72]
DOOR = [0.95, 0.55, 0.20]
FRAME = [0.48, 0.38, 0.62]
CRATE = [0.70, 0.52, 0.32]
TRUNK = [0.45, 0.32, 0.22]
LEAVES = [0.35, 0.65, 0.35]
BENCH = [0.40, 0.55, 0.80]
SPAWN = [1.0, 1.0, 1.0]

IDENTITY = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]


def r(v):
    return round(v, 4)


def cframe(pos, rot=IDENTITY):
    return {"CFrame": {"position": [r(p) for p in pos], "orientation": [[r(x) for x in row] for row in rot]}}


def yaw(angle_rad):
    c, s = math.cos(angle_rad), math.sin(angle_rad)
    tx, tz = -s, c
    zx, zz = -c, -s
    return [[tx, 0, zx], [0, 1, 0], [tz, 0, zz]]


def part(name, size, pos, color, rot=IDENTITY, material="SmoothPlastic", shape=None, **extra):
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
    return {"name": name, "className": "Part", "properties": props}


def model(name, children):
    return {"name": name, "className": "Model", "children": children}


def build():
    radius = INNER_DIAMETER / 2
    ring_r = radius + WALL_THICKNESS / 2
    outer_r = radius + WALL_THICKNESS
    seg_len = 2 * outer_r * math.sin(math.pi / SEGMENTS) + 0.2
    door_indices = [round(angle / (360 / SEGMENTS)) % SEGMENTS for angle in DOOR_ANGLES_DEG]

    floor_d = INNER_DIAMETER + 2 * WALL_THICKNESS + 2
    upright = [[0, -1, 0], [1, 0, 0], [0, 0, 1]]
    floor = part("Floor", [1, floor_d, floor_d], [0, -0.5, 0], FLOOR, upright, shape="Cylinder")

    walls = []
    for i in range(SEGMENTS):
        if i in door_indices:
            continue
        a = math.radians(i * 360 / SEGMENTS)
        pos = [ring_r * math.cos(a), WALL_HEIGHT / 2, ring_r * math.sin(a)]
        walls.append(part(f"Wall{i:02d}", [seg_len, WALL_HEIGHT, WALL_THICKNESS], pos, WALL, yaw(a)))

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
            "Transparency": 0.6,
            "TopSurface": "Smooth",
            "BottomSurface": "Smooth",
            "Neutral": True,
            "Duration": 0,
        },
    }

    crates_a = model("CratesA", [
        part("Crate1", [4, 4, 4], [-16, 2, -6], CRATE, material="WoodPlanks"),
        part("Crate2", [4, 4, 4], [-12, 2, -6], CRATE, material="WoodPlanks"),
        part("Crate3", [4, 4, 4], [-14, 6, -6], CRATE, material="WoodPlanks"),
    ])
    crates_b = model("CratesB", [
        part("Crate1", [4, 4, 4], [15, 2, 12], CRATE, material="WoodPlanks"),
        part("Crate2", [4, 4, 4], [19, 2, 12], CRATE, material="WoodPlanks"),
    ])
    tree = model("Tree", [
        part("Trunk", [9, 3, 3], [12, 4.5, -12], TRUNK, upright, shape="Cylinder"),
        part("Canopy", [9, 9, 9], [12, 11.5, -12], LEAVES, shape="Ball", CanCollide=False, Transparency=0.25),
    ])
    bench = model("Bench", [
        part("Seat", [10, 0.8, 3], [-10, 1.9, 15], BENCH),
        part("LegLeft", [1, 1.5, 3], [-14, 0.75, 15], FRAME),
        part("LegRight", [1, 1.5, 3], [-6, 0.75, 15], FRAME),
    ])

    return {
        "className": "Model",
        "children": [
            floor,
            model("Walls", walls),
            doors,
            spawn,
            model("Props", [crates_a, crates_b, tree, bench]),
        ],
    }


if __name__ == "__main__":
    out = Path(__file__).resolve().parent.parent / "src" / "workspace" / "Arena.model.json"
    out.write_text(json.dumps(build(), indent=2) + "\n", encoding="utf-8")
    print(f"wrote {out}")
