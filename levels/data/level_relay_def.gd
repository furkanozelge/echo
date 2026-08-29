class_name LevelRelayDef
extends Resource

## V7 NEW MECHANIC FAMILY — one signal transformer between source(s) and
## Door(s). Five rules share this one node because they share one shape:
## read named source(s), apply a rule over authoritative ticks, drive an
## AND-gate slot on a Door exactly like a Plate does. They stay five
## distinct MECHANICS to the player — different glyph, different rule,
## different reasoning — while staying one implementation to maintain.
##
## mode:
##   "delay"  output mirrors the source, `param_ticks` later.
##   "pulse"  the source's rising edge emits one `param_ticks` output pulse,
##            whether or not the source is still held.
##   "xor"    output is active while EXACTLY ONE of two sources is active.
##   "count"  output latches once the source has pulsed `param_ticks` times.
##   "latch"  output latches on the source's rising edge; `reset_source`
##            (if set) clears it again.
##
## Sources are addressed by name so a relay can read anything that has an
## active/inactive state, including another relay: "plate:0", "toggle:1",
## "sensor:0", "beacon:0", "resonance:0", "anchor:0", "sync:0", "relay:2".
## DataLevelRunner resolves these after every source node is built.
@export var position: Vector2 = Vector2.ZERO
@export var mode: String = "delay"
@export var sources: PackedStringArray = PackedStringArray()
@export var controls_door_indices: Array[int] = []
## Ticks for "delay"/"pulse"; required pulse COUNT for "count"; unused otherwise.
@export var param_ticks: int = 60
@export var reset_source: String = "" # "latch" only.
## Survives the loop boundary instead of clearing with the rest of the world.
##
## This exists for "count" above all: a Sensor fires ONCE per loop, so a
## Counter that reset every loop could never count past one no matter how many
## Echoes crossed. Persisting makes it the campaign's only mechanic that
## measures HOW MANY SELVES there are — which is the whole reason it earns a
## place. Same deliberate exception to the reset contract EchoAnchor already
## takes, and for the same reason: the quantity is a fact about the attempt,
## not about the loop.
@export var persistent: bool = false
