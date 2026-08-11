class_name LevelDivider
extends Resource

## One interior wall-with-gap splitting the arena, plus the Door that fills
## the gap. Every divider in L4-L10 sits at arena-center-x with a fixed
## gap width — the only two things that ever vary between levels.

@export var y: float = 0.0
@export var gap_width: float = 220.0
## V5.1: lets a divider's gap sit off-center — needed the first time two
## dividers must carve genuinely PARALLEL routes (Temporal Router: branch
## A's door and branch B's door have to be reachable independently, not
## sequential in one corridor). 0.0 (default) reproduces every existing
## level's centered-gap behavior exactly.
@export var gap_center_x_offset: float = 0.0
