extends Node3D
const BUS_NAMES = ["KATARAMA", "ABOOD", "ALYSTAR", "FIRESTER", "MALLESA", "HAPPY NATION", "GEITA EXPRESS", "MANJALE", "ESTHER LUXURY"]
const ROUTES = ["DAR ES SALAAM CITY", "MOROGORO HIGHWAY", "ARUSHA SCENIC ROUTE"]
var speed := 0.0
var steering := 0.0
var gear := 1
var automatic := true
var route_index := 0
var bus_index := 0
var distance := 0.0
var coins := 0
var bus: CharacterBody3D
var camera: Camera3D
var hud: Label
var route_label: Label
var touch_left := false
var touch_right := false
var touch_accel := false
var touch_brake := false

func _ready() -> void:
    _build_world()
    _build_bus()
    _build_camera()
    _build_ui()

func _build_world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.34, 0.58)
    sky_mat.sky_horizon_color = Color(0.72, 0.82, 0.88)
    sky_mat.ground_bottom_color = Color(0.12, 0.18, 0.12)
    sky_mat.ground_horizon_color = Color(0.48, 0.55, 0.42)
    sky_mat.sun_angle_max = 18.0
    e.sky.sky_material = sky_mat
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    e.tonemap_exposure = 1.15
    e.fog_enabled = true
    e.fog_light_color = Color(0.68, 0.76, 0.79)
    e.fog_density = 0.0018
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.72, 0.76, 0.82)
    e.ambient_light_energy = 0.8
    env.environment = e
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_color = Color(1.0, 0.91, 0.76)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 180.0
    add_child(sun)
    _box("Ground", Vector3(0,-0.7,0), Vector3(500,0.5,500), Color(0.19,0.42,0.18))
    _box("Road", Vector3(0,-0.39,0), Vector3(13,0.12,500), Color(0.12,0.13,0.15))
    for z in range(-240,250,12):
        _box("Road marking", Vector3(0,-0.31,z), Vector3(0.22,0.025,5.5), Color(0.96,0.91,0.72))
    for side in [-1, 1]:
        _box("Road edge line", Vector3(side * 6.15, -0.30, 0), Vector3(0.13, 0.025, 500), Color(0.92, 0.88, 0.72))
        _box("Outer shoulder", Vector3(side * 8.2, -0.52, 0), Vector3(2.2, 0.12, 500), Color(0.48, 0.39, 0.25))
    for side in [-1,1]:
        _box("Shoulder", Vector3(side*7,-0.29,0), Vector3(0.25,0.04,500), Color(0.75,0.68,0.52))
        for z in range(-220,240,26):
            _tree(side*randf_range(15,24),z)
            var bx := side * randf_range(25, 42)
            var bw := randf_range(8, 13)
            var bd := randf_range(9, 15)
            var bh := randf_range(4.5, 8.0)
            var wall_color := [Color(0.72,0.54,0.36), Color(0.78,0.72,0.57), Color(0.55,0.49,0.39)][randi_range(0,2)]
            _box("Tanzania roadside building", Vector3(bx,bh/2,z+8), Vector3(bw,bh,bd), wall_color)
            _box("Building roof", Vector3(bx,bh+0.12,z+8), Vector3(bw+0.5,0.25,bd+0.5), Color(0.28,0.18,0.13))
            for wy in [1.5, 3.2]:
                if wy < bh - 0.5:
                    _box("Blue glass window", Vector3(bx-side*(bw/2+0.02),wy,z+8), Vector3(0.05,1.0,1.25), Color(0.12,0.34,0.48))
    _box("Bus stand", Vector3(22,0.1,-35), Vector3(25,0.25,18), Color(0.35,0.36,0.34))
    _box("Stand roof", Vector3(22,5,-35), Vector3(25,0.5,18), Color(0.12,0.25,0.42))
    for x in [11.0, 22.0, 33.0]:
        _box("Bus stand pillar", Vector3(x,2.5,-35), Vector3(0.35,5,0.35), Color(0.78,0.78,0.72))
    _box("Bus stand sign", Vector3(22,6.2,-44.2), Vector3(10,1.5,0.3), Color(0.04,0.20,0.31))

func _box(label: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var m := BoxMesh.new()
    m.size = size
    var n := MeshInstance3D.new()
    n.name = label
    n.mesh = m
    n.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.85
    n.material_override = mat
    add_child(n)
    return n

func _tree(x: float, z: float) -> void:
    _box("Tree trunk",Vector3(x,1.2,z),Vector3(0.8,2.4,0.8),Color(0.28,0.16,0.08))
    var crown := _box("Tree crown",Vector3(x,3.4,z),Vector3(3.2,3.2,3.2),Color(0.12,0.34,0.12))
    crown.mesh = SphereMesh.new()
    var crown_mat := StandardMaterial3D.new()
    crown_mat.albedo_color = Color(0.10, randf_range(0.25,0.40), 0.12)
    crown_mat.roughness = 1.0
    crown.material_override = crown_mat
    var crown2 := _box("Tree foliage", Vector3(x+0.9,3.0,z+0.4), Vector3(2.2,2.5,2.2), Color(0.13,0.36,0.14))
    crown2.mesh = SphereMesh.new()

func _build_bus() -> void:
    bus = CharacterBody3D.new()
    bus.name = "PlayerBus"
    add_child(bus)
    var body := MeshInstance3D.new()
    var m := BoxMesh.new()
    m.size = Vector3(3,3.6,10.5)
    body.mesh = m
    body.position.y = 2.1
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.82,0.12,0.08)
    paint.metallic = 0.25
    body.material_override = paint
    bus.add_child(body)
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.035, 0.16, 0.23, 0.88)
    glass.metallic = 0.35
    glass.roughness = 0.18
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    _bus_part("Front windscreen", Vector3(0,3.0,-5.28), Vector3(2.45,1.35,0.08), glass)
    _bus_part("Rear window", Vector3(0,3.0,5.28), Vector3(2.35,1.25,0.08), glass)
    for side in [-1, 1]:
        for z in [-3.7,-1.8,0.1,2.0,3.9]:
            _bus_part("Passenger window", Vector3(side*1.53,2.95,z), Vector3(0.06,1.25,1.45), glass)
        _bus_part("Lower side skirt", Vector3(side*1.52,0.75,0), Vector3(0.12,0.45,8.8), paint)
    var lamp := StandardMaterial3D.new()
    lamp.albedo_color = Color(1.0,0.88,0.55)
    lamp.emission_enabled = true
    lamp.emission = Color(1.0,0.75,0.35)
    lamp.emission_energy_multiplier = 1.4
    for x in [-1.05,1.05]:
        _bus_part("Headlight", Vector3(x,1.05,-5.34), Vector3(0.48,0.32,0.12), lamp)
    _bus_part("Front bumper", Vector3(0,0.55,-5.35), Vector3(2.8,0.28,0.25), StandardMaterial3D.new())
    for x in [-1.55,1.55]:
        for z in [-3.5,3.5]:
            var w := MeshInstance3D.new()
            var cm := CylinderMesh.new()
            cm.top_radius = 0.72
            cm.bottom_radius = 0.72
            cm.height = 0.38
            w.mesh = cm
            w.rotation.z = PI/2
            w.position = Vector3(x,0.8,z)
            var rubber := StandardMaterial3D.new()
            rubber.albedo_color = Color(0.025,0.025,0.03)
            w.material_override = rubber
            bus.add_child(w)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(3,3.6,10.5)
    collision.shape = shape
    collision.position.y = 2.1
    bus.add_child(collision)

func _bus_part(label: String, pos: Vector3, size: Vector3, material: StandardMaterial3D) -> void:
    var part := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    part.name = label
    part.mesh = mesh
    part.position = pos
    part.material_override = material
    bus.add_child(part)

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(0,7,13)
    camera.rotation_degrees = Vector3(-17,0,0)
    bus.add_child(camera)
    camera.current = true

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := ColorRect.new()
    panel.color = Color(0.015,0.025,0.04,0.78)
    panel.position = Vector2(12,12)
    panel.size = Vector2(390,112)
    layer.add_child(panel)
    hud = Label.new()
    hud.position = Vector2(26,20)
    hud.add_theme_font_size_override("font_size",22)
    hud.add_theme_color_override("font_color",Color.WHITE)
    layer.add_child(hud)
    route_label = Label.new()
    route_label.position = Vector2(420,20)
    route_label.add_theme_font_size_override("font_size",20)
    route_label.add_theme_color_override("font_color",Color.WHITE)
    layer.add_child(route_label)
    _button(layer,"◀",Vector2(24,560),Vector2(100,100),"left")
    _button(layer,"▶",Vector2(140,560),Vector2(100,100),"right")
    _button(layer,"BRAKE",Vector2(900,570),Vector2(135,85),"brake")
    _button(layer,"ACCEL",Vector2(1050,570),Vector2(135,85),"accel")
    _button(layer,"GEAR +",Vector2(1080,450),Vector2(105,55),"gear")
    _button(layer,"CAM",Vector2(950,450),Vector2(105,55),"camera")
    _button(layer,"ROUTE",Vector2(24,130),Vector2(125,55),"route")
    _button(layer,"BUS",Vector2(160,130),Vector2(110,55),"bus")
    _button(layer,"AUTO",Vector2(280,130),Vector2(110,55),"mode")

func _button(layer: CanvasLayer, caption: String, pos: Vector2, size: Vector2, action: String) -> void:
    var b := Button.new()
    b.text = caption
    b.position = pos
    b.size = size
    b.add_theme_font_size_override("font_size",19)
    b.button_down.connect(_press.bind(action,true))
    b.button_up.connect(_press.bind(action,false))
    if action in ["gear","camera","route","bus","mode"]:
        b.pressed.connect(_action.bind(action))
    layer.add_child(b)

func _press(action: String, down: bool) -> void:
    match action:
        "left": touch_left = down
        "right": touch_right = down
        "accel": touch_accel = down
        "brake": touch_brake = down

func _action(action: String) -> void:
    match action:
        "gear":
            automatic = false
            gear = gear % 6 + 1
        "camera":
            camera.position = Vector3(0,3,-1) if camera.position.z > 0 else Vector3(0,7,13)
            camera.rotation_degrees = Vector3(-8,0,0) if camera.position.z < 0 else Vector3(-17,0,0)
        "route":
            route_index = (route_index+1)%ROUTES.size()
            bus.position = Vector3.ZERO
            distance = 0
        "bus":
            bus_index = (bus_index+1)%BUS_NAMES.size()
        "mode":
            automatic = not automatic
            gear = 1

func _process(delta: float) -> void:
    var accel := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or touch_accel
    var brake := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or touch_brake
    var left := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or touch_left
    var right := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or touch_right
    speed = move_toward(speed,180.0 if accel else 0.0,(24.0 if accel else 10.0)*delta)
    if brake: speed = maxf(0,speed-65*delta)
    steering = move_toward(steering,float(right)-float(left),delta*2.4)
    bus.rotation.y -= steering*delta*(0.15+speed*0.002)
    bus.position += -bus.global_transform.basis.z*speed/3.6*delta
    distance += speed/3600.0*delta
    if automatic: gear = clampi(int(speed/28.0)+1,1,6)
    coins = int(distance*10)
    hud.text = "%s\n%03d km/h   GEAR %s\nDIST %.1f km   COINS %d" % [BUS_NAMES[bus_index],int(speed),"D" if automatic else str(gear),distance,coins]
    route_label.text = ROUTES[route_index]+"\nOFFLINE • FREE DRIVE"

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        get_tree().quit()
