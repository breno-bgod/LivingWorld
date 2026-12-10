extends SceneTree
const Motor=preload("res://scripts/animation/body_actions.gd")
func _initialize() -> void:
	var m=Motor.new()
	m.jump()
	assert(m.state=="jump")
	var height:=0.0
	var apex:=0.0
	for i in range(120):
		m.advance(1.0/60.0)
		height+=m.gravity_step(1.0/60.0)
		apex=maxf(apex,height)
		if height<=0.0:
			m.land()
			break
	assert(apex>.5 and apex<1.2)
	assert(m.state=="land")
	m.advance(.4)
	assert(m.state=="")
	m.trip(Vector3.FORWARD)
	assert(m.state=="trip")
	m.advance(.7)
	assert(m.state=="" and m.cooldown>0.0)
	m.enter("dive",.8,Vector3.FORWARD)
	m.advance(.9)
	assert(m.state=="")
	m.enter("fight",.48)
	m.advance(.2)
	assert(m.state=="fight" and not m.struck)
	m.struck=true
	m.advance(.4)
	assert(m.state=="" and not m.struck)
	print("Body action state tests passed")
	quit()
