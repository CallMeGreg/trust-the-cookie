class_name GlossarySheet
extends Sheet
## Every word the game uses, one line each.

const WORDS := [
	["Crack", "Add a cookie to the meal. It can't be taken back."],
	["Box", "Keep one cookie for later: before any crack, or after one while the meal goes on. It waits through meals and overnight, and can be cracked on any plate."],
	["Send back", "Swap the whole plate for three new cookies, before cracking. The box goes back to what it held when the plate came."],
	["Meal", "Five cracked cookies. Up to three meals add up to the day's target."],
	["Hit", "A cracked cookie whose number is on your ticket."],
	["Heat", "What a hit on that number adds to Ticket."],
	["Pattern", "Runs, repeats, equal steps and more. Only the best one counts."],
	["Luck", "Base × Pattern × Ticket, then anything that multiplies the Final."],
	["Lucky Break", "All five cookies are hits. Final ×2."],
	["Growth", "The meal that clears the day heats up its lucky numbers and levels up its pattern."],
	["Tag", "Wealth, Social, Wonder, Opportunity or Misfortune. Only some fortunes and curses care."],
	["Curse", "Days 3, 6, 9 and 12 change one rule. The shop tells you which one the evening before."],
	["On the house", "Once per run, a day that ends at 75% of the target or better is covered. No pay, no growth. Only at the Counter, and not on day 12."],
]


func _init() -> void:
	super()
	heading = "Glossary"


func build() -> void:
	for w: Array in WORDS:
		var words := Rich.new(15.0, Style.CREAM_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false)
		words.shrink = false
		words.fit_content = true
		words.say("[b][color=#fdf1d9]%s.[/color][/b] %s" % w)
		body.add_child(words)
	var close_button := GameButton.new("Close", GameButton.Look.DARK)
	close_button.pressed.connect(func() -> void: main.close_sheet())
	footer.add_child(close_button)
