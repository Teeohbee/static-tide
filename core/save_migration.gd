class_name SaveMigration
# Brings an older save up to GameState.SAVE_VERSION a version at a time. Bumping SAVE_VERSION means adding the step
# from the old version to steps; v1 and v2 came before the jobs and the night, so they have none and aren't loaded.

static var steps: Dictionary = {}  # from version -> func(data: Dictionary) -> Dictionary, giving the next version's

# The save at version to, or {} when a step on the way is missing. data itself is left as it was.
static func migrate(data: Dictionary, to: int, with_steps: Dictionary = steps) -> Dictionary:
	var migrated := data.duplicate(true)
	var version := int(migrated.get("version", 0))
	while version < to:
		if not with_steps.has(version):
			return {}
		migrated = with_steps[version].call(migrated)
		version += 1
		migrated["version"] = version
	return migrated
