class_name HomeKioskMenu
extends ShopMenu
# The Junk and Joy kiosk at Home. What you order is flown to the tug when you step away.

func _init(home: Home) -> void:
	super(home, "catalogue")

func choose(id: String) -> void:
	if id == "back":
		(zone as Home).leave_the_kiosk()
	else:
		super(id)

func _buy(upgrade_id: String) -> void:
	var due := (zone as Home).orders_due
	due.append(upgrade_id)
	super(upgrade_id)
	if Upgrades.level(GameState.upgrades, upgrade_id) == 0:
		due.erase(upgrade_id)

func _sold(tier: Dictionary) -> String:
	return "%s ordered. The drone sets off when you're done." % tier.name
