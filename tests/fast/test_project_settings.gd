extends GdUnitTestSuite
# Project settings the rest of the game and the shipping layer rely on.

func test_the_build_carries_a_semantic_version_string() -> void:
	var version_string: String = ProjectSettings.get_setting("application/config/version", "")
	var semantic_version_pattern := RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$")
	assert_object(semantic_version_pattern.search(version_string)) \
		.override_failure_message("application/config/version is '%s', expected MAJOR.MINOR.PATCH" % version_string) \
		.is_not_null()
