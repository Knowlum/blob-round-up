import json
import math
from pathlib import Path

INNER_DIAMETER = 60
WALL_THICKNESS = 2
WALL_HEIGHT = 6
SEGMENTS = 24
DOOR_ANGLES_DEG = [270, 30, 150]
UNIT = 4.0

YOGURT = [0.89, 0.77, 0.64]
SWIRL_LIGHT = [0.9, 0.81, 0.7]
SWIRL_DARK = [0.85, 0.71, 0.57]
BOWL = [0.88, 0.79, 0.68]
BOWL_RIM = [0.88, 0.8, 0.7]
BOWL_OUTSIDE = [0.82, 0.74, 0.64]
DOOR = [0.95, 0.55, 0.20]
FRAME = [0.48, 0.38, 0.62]
SPAWN = [1.0, 1.0, 1.0]

HITBOX_COLOR = [1.0, 1.0, 1.0]

IDENTITY = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
UPRIGHT = [[0, -1, 0], [1, 0, 0], [0, 0, 1]]

VISUAL = {"CanCollide": False, "CanQuery": False, "CanTouch": False}
HITBOX = {"Transparency": 1, "CastShadow": False}


def r(v):
    return round(v, 4)


def matmul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def apply(m, v):
    return [sum(m[i][k] * v[k] for k in range(3)) for i in range(3)]


def rot_y(deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return [[c, 0, s], [0, 1, 0], [-s, 0, c]]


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


class Frame:
    def __init__(self, origin, rot):
        self.origin = origin
        self.rot = rot

    def place(self, local_pos, local_rot=IDENTITY):
        p = apply(self.rot, local_pos)
        return [self.origin[i] + p[i] for i in range(3)], matmul(self.rot, local_rot)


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
    return floor, model("Bowl", [base, foot] + rim), model("Walls", walls), doors


def swirls(radius):
    out = []
    arms = 3
    steps = 26
    for arm in range(arms):
        start = arm * 2 * math.pi / arms + 0.4
        pts = []
        for i in range(steps + 1):
            t = i / steps
            rr = 2.5 + t * (radius - 4.5)
            th = start + t * 1.55 * math.pi
            pts.append((rr * math.cos(th), rr * math.sin(th), t))
        for i in range(steps):
            x0, z0, t0 = pts[i]
            x1, z1, _ = pts[i + 1]
            dx, dz = x1 - x0, z1 - z0
            length = math.hypot(dx, dz)
            a = math.atan2(-dx / length, dz / length)
            width = 1.0 + 2.6 * math.sin(math.pi * min(1.0, t0 * 1.1))
            nx, nz = -dz / length, dx / length
            mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
            out.append(part(f"Swirl{arm}_{i:02d}", [length + 0.35, 0.04, width], [mx, 0.02, mz], SWIRL_LIGHT, yaw(a), **VISUAL))
            off = width / 2 + 0.55
            out.append(part(f"SwirlEdge{arm}_{i:02d}", [length + 0.35, 0.03, 1.1], [mx + nx * off, 0.015, mz + nz * off], SWIRL_DARK, yaw(a), **VISUAL))
    return model("Swirls", out)


def hitbox(name, size, pos, rot=IDENTITY):
    return part(name, size, pos, HITBOX_COLOR, rot, **HITBOX)


def mango_cubes(origin, yaw_deg):
    f = Frame(origin, rot_y(yaw_deg))
    cubes = [
        ("CubeLeft", (0.925, 0.975, 0.80), (-0.487, 0.0, 0.40), -2.0),
        ("CubeRight", (0.955, 0.975, 0.80), (0.477, 0.005, 0.40), 3.0),
        ("CubeTop", (0.95, 0.92, 0.84), (-0.02, 0.0, 1.22), 3.0),
    ]
    parts = []
    for name, (sx, sy, sz), (px, py, pz), deg in cubes:
        pos, rot = f.place([px * UNIT, pz * UNIT, -py * UNIT], rot_y(deg))
        parts.append(hitbox(name, [sx * UNIT, sz * UNIT, sy * UNIT], pos, rot))
    return model("MangoCubes", parts)


def strawberry(origin, yaw_deg, scale, height):
    f = Frame(origin, rot_y(yaw_deg))
    pos, rot = f.place([0, height / 2, 1.4 * scale])
    return model("Strawberry", [hitbox("Body", [7.6 * scale, height, 10.2 * scale], pos, rot)])


def peach_wedge(origin, yaw_deg, scale, height):
    f = Frame(origin, rot_y(yaw_deg))
    half_w = 10.76 / 2 * scale
    depth = 5.56 * scale
    chord_z = -depth / 2
    radius = (half_w ** 2 + depth ** 2) / (2 * depth)
    cz = chord_z + depth - radius
    slices = 8
    w = 2 * half_w / slices
    parts = []
    for i in range(slices):
        x = -half_w + (i + 0.5) * w
        edge = min(abs(x) + w / 2, radius)
        z_arc = cz + math.sqrt(max(radius ** 2 - edge ** 2, 0.0))
        d = max(z_arc - chord_z, 0.6)
        pos, rot = f.place([x, height / 2, chord_z + d / 2])
        parts.append(hitbox(f"Slice{i + 1}", [w + 0.02, height, d], pos, rot))
    return model("PeachWedge", parts)


def shortbread(origin, yaw_deg, scale, height):
    f = Frame(origin, rot_y(yaw_deg))
    pos, rot = f.place([0, height / 2, 0])
    return model("Shortbread", [hitbox("Body", [12.4 * scale, height, 5.0 * scale], pos, rot)])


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

    props = model("Props", [
        mango_cubes([-14.17, 0, -7.39], 0),
        strawberry([10.09, 0, -9.04], -51.5, 1.113, 6.6),
        peach_wedge([14.09, 0, 11.92], 6.1, 1.276, 2.7),
        shortbread([-9.98, 0, 15.08], -3.8, 1.18, 1.1),
    ])

    return {
        "className": "Model",
        "children": [
            floor,
            bowl_model,
            swirls(radius),
            walls,
            doors,
            spawn,
            props,
        ],
    }


if __name__ == "__main__":
    out = Path(__file__).resolve().parent.parent / "src" / "workspace" / "Arena.model.json"
    out.write_text(json.dumps(build(), indent=2) + "\n", encoding="utf-8")
    print(f"wrote {out}")
