class_name Part
extends Node
## One piece of something too big for a single file. The owner makes it
## and hands it a reference to itself. A Part keeps its own state, but
## whatever it spawns goes under the owner, not under the Part.

## Attach `part` to `to`; `back` names the part's variable for the owner.
static func of(to: Node, part: Part, back: String) -> Part:
	part.set(back, to)
	part.name = (part.get_script() as Script).get_global_name()
	to.add_child(part, false, Node.INTERNAL_MODE_BACK)
	return part
