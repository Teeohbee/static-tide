extends GameSuite
# Every sign in the built ward renders whole, and its Japanese is on the checked list

@warning_ignore("unused_parameter")
func before(do_skip := true, skip_reason := "The old world's look; the game now runs in world_v2") -> void:
	pass

var ward: Variant

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)

func _signs() -> Array:
	return ward.find_children("*", "NeonSign", true, false)

func test_every_sign_renders_with_no_missing_glyphs() -> void:
	assert_int(_signs().size()).is_greater(50)
	for sign: NeonSign in _signs():
		var ok := WardScript.missing(sign.text.replace("\n", "")) == "" if sign.ward_script else NeonSign.covers(sign.text)
		assert_bool(ok).override_failure_message(sign.text).is_true()

func test_every_japanese_sign_word_is_on_the_checked_list() -> void:
	for sign: NeonSign in _signs():
		var word := sign.text.replace("\n", "")
		if not sign.ward_script and _has_japanese(word):
			assert_bool(SignWords.JAPANESE.has(word)).override_failure_message(word).is_true()

func test_the_ward_has_signs_in_its_own_script() -> void:
	assert_int(_signs().filter(func(s: NeonSign) -> bool: return s.ward_script).size()).is_greater(5)

func _has_japanese(word: String) -> bool:
	for c in word:
		if c.unicode_at(0) > 0x2E80:
			return true
	return false

func test_no_street_sign_hangs_longer_than_its_bracket_allows() -> void:
	var street := SignWords.STREET.map(func(w: String) -> String: return w.trim_prefix(SignWords.WARD_MARK).replace(" ", ""))
	for sign: NeonSign in _signs():
		if not sign.text.contains("\n") or not street.has(sign.text.replace("\n", "")):
			continue
		assert_int(sign.text.split("\n").size()).override_failure_message(sign.text).is_less_equal(DistrictKit.VERTICAL_LETTERS)
