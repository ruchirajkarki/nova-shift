class_name State
extends RefCounted
## One moment of a room. Never changed once made: every act gives a new one.

var stage := 0
var at := Vector4i.ZERO
var dim := 1
## Quarter turns the room has made.
var turn := 0
## -1 he falls down, 1 he falls up.
var fall := -1
## Phase: one layer thick along the hidden axis, until he leaves 4D.
var thin := false
var beat := 0
## Steps left before time moves again.
var held := 0
## One bit for each key he has.
var keys := 0
## The cell the Follower is in, or -1.
var foe := -1
## Where he was on the last few beats, oldest first, if there is an echo of him.
var trail: Array[State] = []
var shifts := 0
var powers := Vector4i.ZERO
var moves := 0
var used_shifts := 0
var used_powers := 0
var won := false


func copy() -> State:
	var s := State.new()
	s.stage = stage
	s.at = at
	s.dim = dim
	s.turn = turn
	s.fall = fall
	s.thin = thin
	s.beat = beat
	s.held = held
	s.keys = keys
	s.foe = foe
	s.trail = trail
	s.shifts = shifts
	s.powers = powers
	s.moves = moves
	s.used_shifts = used_shifts
	s.used_powers = used_powers
	s.won = won
	return s


## Only what it takes to know which cells he fills.
func body() -> State:
	var s := State.new()
	s.at = at
	s.dim = dim
	s.turn = turn
	s.fall = fall
	s.thin = thin
	return s


## Everything, as numbers. The tests hold it against what the TypeScript rules say.
func line() -> Array:
	var way := 7
	for b in trail:
		way = (way * 31 + b.at.x * 7 + b.at.z * 5 + b.at.w * 3 + b.dim) % 65536
	return [
		stage, at.x, at.y, at.z, at.w, dim, turn, fall, int(thin), beat, held, keys, foe, way, shifts,
		powers.x, powers.y, powers.z, powers.w, moves, used_shifts, used_powers, int(won),
	]
