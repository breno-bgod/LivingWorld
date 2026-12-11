extends RefCounted
# Rates are gameplay parameters, not zoological estimates. All ages in days.
const DATA: Dictionary={
	"rabbit":{"label":"Coelho","adult":100,"life":1800,"gestation":32,"chance":.035,"litter":3,"feed":.12,"cap":32,"meat":1},
	"deer":{"label":"Cervo","adult":450,"life":5400,"gestation":210,"chance":.012,"litter":1,"feed":.32,"cap":18,"meat":4},
	"wolf":{"label":"Lobo","adult":450,"life":4320,"gestation":63,"chance":.002,"litter":2,"feed":0.0,"cap":6,"meat":0},
	# Fase 8 (Fase 5): o tigre existe SO como dado (cap 1) e NAO esta
	# em WILD — nunca e sorteado por Population.seed(). Ele so aparece
	# como evento abstrato (ver Tiger em society.gd daily()). Antes de
	# gerar um tigre de verdade, falta arte: SIZE/RESPONSE/STRIDE em
	# visuals.gd e o desenho em animal_art.gd nao tem "tiger" — gerar
	# um animal tigre hoje quebraria visuals.tick().
	"tiger":{"label":"Tigre","adult":900,"life":5400,"gestation":100,"chance":0.0,"litter":1,"feed":0.0,"cap":1,"meat":8},
	"goat":{"label":"Cabra","adult":300,"life":4320,"gestation":150,"chance":.014,"litter":1,"feed":.25,"cap":16,"meat":3},
	"hen":{"label":"Galinha","adult":120,"life":2160,"gestation":21,"chance":.035,"litter":2,"feed":.08,"cap":20,"meat":1}
}
const WILD: Array[String]=["rabbit","deer","wolf","goat","hen"]
static func count(h: Dictionary,kind: String,domestic: int=-1) -> int:
	var total:=0
	for a in h.animals:
		if a.kind==kind and (domestic<0 or int(a.domestic)==domestic): total+=1
	return total
static func create(id: int,kind: String,age: int,sex: int,domestic: bool,position: Vector2,day: int) -> Dictionary:
	return {"id":id,"kind":kind,"age":age,"sex":sex,"domestic":domestic,"health":100.0,"hunger":0.0,"due":-1,"mother":-1,"father":-1,"position":position,"born":day-age,"last_move":day-90}
