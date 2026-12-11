extends RefCounted
const GRAVITY := 11.5
const JUMP_SPEED := 4.6
const FIGHT_DURATION := .48
const FIGHT_CONTACT := .18
var state := ""
var elapsed := 0.0
var duration := 0.0
var vertical_speed := 0.0
var direction := Vector3.ZERO
var struck := false
var cooldown := 0.0
func enter(kind: String, seconds: float, heading: Vector3 = Vector3.ZERO) -> void:
	state=kind
	elapsed=0.0
	duration=seconds
	direction=heading
	struck=false
func reset() -> void:
	enter("",0.0)
	vertical_speed=0.0
func jump() -> void:
	enter("jump",.4)
	vertical_speed=JUMP_SPEED
func airborne() -> bool:
	return state in ["jump","fall"]
func advance(dt: float) -> void:
	cooldown=maxf(0.0,cooldown-dt)
	if state=="": return
	elapsed+=dt
	if not airborne() and elapsed>=duration: reset()
func gravity_step(dt: float) -> float:
	vertical_speed-=GRAVITY*dt
	if state=="jump" and vertical_speed<=0.0: enter("fall",.4)
	return vertical_speed*dt
func land() -> void:
	var hard:=vertical_speed < -5.8
	vertical_speed=0.0
	enter("land",.30 if hard else .17)
func trip(heading: Vector3) -> void:
	enter("trip",.62,heading)
	cooldown=1.1
func progress() -> float:
	return clampf(elapsed/maxf(duration,.001),0.0,1.0)
