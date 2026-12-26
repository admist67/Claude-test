class_name Money
extends RefCounted
## How sums are written.

## A thin gap that never breaks the line.
const GAP := "\u00a0"
## Roubles for a tonne of whatever came down.
const SCRAP := 10


static func for_scrap(tonnes_down: float) -> int:
	return floori(maxf(tonnes_down, 0.0)) * SCRAP


static func text(sum: int) -> String:
	return number(sum) + GAP + "₽"


static func number(sum: int) -> String:
	var digits := str(absi(sum))
	var made := ""
	while digits.length() > 3:
		made = GAP + digits.right(3) + made
		digits = digits.left(-3)
	return ("−" if sum < 0 else "") + digits + made


static func plus(sum: int) -> String:
	return "+" + text(sum)


static func tonnes(mass: float) -> String:
	return ("%.1f" % mass).replace(".", ",") + GAP + "т"
