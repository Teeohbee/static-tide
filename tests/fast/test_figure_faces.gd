extends GdUnitTestSuite
# Faces are planes with nothing drawn on them: no eyes, brows or mouth. A character's accent is a prop, not a feature

var _figures: Array[Node3D] = []

func after_test() -> void:
	for f in _figures:
		f.free()
	_figures.clear()

func _make(spec: Dictionary) -> Node3D:
	var f := FigureKit.make(spec)
	_figures.append(f)
	return f

func _tris(spec: Dictionary) -> int:
	var m := ProcMesh.Merger.new()
	var g := ProcMesh.Merger.new()
	FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D.IDENTITY, spec)
	var tris := 0
	for merger: ProcMesh.Merger in [m, g]:
		for key: Material in merger._parts:
			tris += merger._parts[key].i.size() / 3
	return tris

func test_a_named_figure_has_no_mouth_node() -> void:
	assert_object(_make({"hair_style": "bald"}).find_child("Mouth", true, false)).is_null()
	assert_object(_make(WardBuilder.RUI_SPEC).find_child("Mouth", true, false)).is_null()

func test_the_named_cast_wear_their_accents() -> void:
	assert_str(WardBuilder.RUI_SPEC.eyes).is_equal("glasses")
	assert_str(WardBuilder.HEX_SPEC.eyes).is_equal("visor")
	assert_str(FisherFigure.SPEC.hat).is_equal("knit")
	assert_int(_tris({"eyes": "glasses"})).is_greater(_tris({}))
	assert_int(_tris({"eyes": "visor"})).is_greater(_tris({"eyes": "shades"}))
