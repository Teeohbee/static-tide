extends GdUnitTestSuite
# Faces in big painted blocks: eyes and brows that read on a handheld, a mouth that opens, and an accent for
# each of the named cast

var _figures: Array[Node3D] = []

func after_test() -> void:
	for f in _figures:
		f.free()
	_figures.clear()

func _make(spec: Dictionary) -> Node3D:
	var f := FigureKit.make(spec)
	_figures.append(f)
	return f

func _tris(spec: Dictionary, mouth_apart := false) -> int:
	var m := ProcMesh.Merger.new()
	var g := ProcMesh.Merger.new()
	FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D.IDENTITY, spec, mouth_apart)
	var tris := 0
	for merger: ProcMesh.Merger in [m, g]:
		for key in merger._parts:
			tris += merger._parts[key].i.size() / 3
	return tris

func _mouth_height(figure: Node3D) -> float:
	var mouth: Node3D = figure.find_child("Mouth", true, false)
	var mesh := (mouth.get_child(0) as MeshInstance3D)
	return (mouth.transform * mesh.get_aabb()).size.y

func test_eyes_are_big_painted_blocks() -> void:
	assert_float(FigureKit.EYE_SIZE.x * FigureKit.EYE_SIZE.y).is_greater_equal(2.5 * 0.026 * 0.012)

func test_a_named_figure_has_a_mouth_of_its_own_on_the_front_of_its_face() -> void:
	var f := _make({"hair_style": "bald"})
	var mouth: Node3D = f.find_child("Mouth", true, false)
	assert_object(mouth).is_not_null()
	var at := Vector3.ZERO
	for node: Node3D in [mouth, mouth.get_parent(), mouth.get_parent().get_parent(), f.get_node("pelvis")]:
		at += node.position
	assert_float(at.y).is_between(1.5, 1.75)
	assert_float(at.z).is_less(-0.09)

func test_the_mouth_opens_and_closes() -> void:
	var f := _make({})
	var closed := _mouth_height(f)
	FigureKit.open_mouth(f, 1.0)
	assert_float(_mouth_height(f)).is_greater(closed * 2.0)
	FigureKit.open_mouth(f, 0.0)
	assert_float(_mouth_height(f)).is_equal_approx(closed, 0.0001)

func test_a_crowd_figure_keeps_its_mouth_in_the_merged_mesh() -> void:
	assert_int(_tris({}, false)).is_greater(_tris({}, true))

func test_the_named_cast_wear_their_accents() -> void:
	assert_str(WardBuilder.RUI_SPEC.eyes).is_equal("glasses")
	assert_str(WardBuilder.HEX_SPEC.eyes).is_equal("visor")
	assert_str(FisherFigure.SPEC.hat).is_equal("hood")
	assert_int(_tris({"eyes": "glasses"})).is_greater(_tris({}))
	assert_int(_tris({"eyes": "visor"})).is_greater(_tris({"eyes": "shades"}))
