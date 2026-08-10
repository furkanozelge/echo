class_name LevelDivider
extends Resource

## One interior wall-with-gap splitting the arena, plus the Door that fills
## the gap. Every divider in L4-L10 sits at arena-center-x with a fixed
## gap width — the only two things that ever vary between levels.

@export var y: float = 0.0
@export var gap_width: float = 220.0
