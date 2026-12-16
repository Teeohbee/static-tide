extends GameSuite

func test_every_hints_tokens_resolve_for_pad_and_keyboard() -> void:
	for moment in Onboarding.HINTS:
		for mode in [InputGlyphs.Mode.PAD, InputGlyphs.Mode.KEY]:
			var text := Onboarding.resolve(Onboarding.HINTS[moment], mode)
			assert_str(text).override_failure_message("%s %s" % [moment, text]).not_contains("{")
			assert_str(text).not_contains("}")

func test_hints_name_buttons_by_token_not_by_letter() -> void:
	for moment in Onboarding.HINTS:
		var text: String = Onboarding.HINTS[moment]
		for hard_coded in [" A ", "(A ", " A)", "press A", "Press A"]:
			assert_str(text).override_failure_message("%s: %s" % [moment, hard_coded]).not_contains(hard_coded)

func test_a_token_draws_as_the_glyph_for_the_device_in_hand() -> void:
	assert_str(Onboarding.resolve("Press {act}.", InputGlyphs.Mode.PAD)).is_equal("Press [A].")
	var key := InputGlyphs.keycap("A")
	assert_str(key).is_not_empty()
	assert_str(Onboarding.resolve("Press {act}.", InputGlyphs.Mode.KEY)).is_equal("Press [%s]." % key)
	assert_str(Onboarding.resolve("{back} {reel} {log}", InputGlyphs.Mode.PAD)).is_equal("[B] [RT] [Y]")

func test_every_hint_has_a_title() -> void:
	for moment in Onboarding.HINTS:
		assert_str(Onboarding.TITLES.get(moment, "")).override_failure_message(moment).is_not_empty()

func test_the_card_shows_a_hint_and_act_dismisses_it() -> void:
	var card: HintCard = auto_free(HintCard.new())
	add_child(card)
	card.show_hint(Onboarding.FIRST_MORNING)
	assert_bool(card.visible).is_true()
	assert_str(card.title_label.text).is_equal(Onboarding.TITLES[Onboarding.FIRST_MORNING].to_upper())
	assert_str(card.body_label.text).not_contains("{")
	card.dismiss()
	assert_bool(card.visible).is_false()
