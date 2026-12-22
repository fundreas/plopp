class_name LevelList
extends Resource
## The levels in play order (data/levels/levels.tres). Each one unlocks when the one
## before it has at least one star. A new level: its .tres file plus one entry here.

@export var levels: Array[LevelData] = []
