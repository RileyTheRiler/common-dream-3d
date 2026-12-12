extends "res://scripts/locations/set_pieces.gd"
## Stern at negative Z. Station widths shape the keel, planking and gunwale.
const STATIONS := [[-4.1, 1.02, 0.0], [-3.3, 1.38, 0.0], [-1.4, 1.54, 0.0], [1.2, 1.53, 0.04], [2.7, 1.22, 0.19], [3.8, 0.62, 0.37], [4.55, 0.035, 0.56]]
var gangway: Node3D
var engine: Node3D

func edge(i: int, side: float, y: float, width: float) -> Vector3:
	var station: Array = STATIONS[i]
	return Vector3(side * station[1] * width, y + station[2], station[0])

func strip(y: float, w: float, high: float, wide: float, tint: Color) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, STATIONS.size()):
		for side in [-1, 1]:
			var a := edge(i-1, side, y, w)
			var b := edge(i, side, y, w)
			var c := edge(i, side, high, wide)
			var d := edge(i-1, side, high, wide)
			for pt in [a,b,c,a,c,d] if side == -1 else [a,c,b,a,d,c]:
				surface.add_vertex(pt)
	surface.generate_normals()
	var plank := piece(self, surface.commit(), Vector3.ZERO, tint)
	var mat := plank.material_override.duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	plank.material_override = mat

func build(beached: bool) -> void:
	name = "Linnet"
	strip(-0.82, 0.14, 0.13, 0.89, Color("#713e30"))
	strip(0.13, 0.89, 1.04, 1.0, TEAL)
	strip(1.04, 1.0, 1.12, 1.02, LINEN)
	strip(1.12, 1.02, 1.29, 1.03, TEAL)
	strip(1.29, 1.03, 1.36, 1.04, WOOD)
	strip(1.03, 1.0, 1.03, 0, WOOD)
	box(self, Vector3(0,0.65,-4.09), Vector3(2.06,1.4,0.06), TEAL)
	box(self, Vector3(0,1.68,0.42), Vector3(2.21,1.25,2.48), LINEN)
	for side in [-1,1]:
		for z in [-0.42,0.18,0.78,1.38]:
			box(self, Vector3(side*1.12,2.14,z), Vector3(0.06,0.61,0.49), DARK)
			box(self, Vector3(side*1.16,2.15,z), Vector3(0.035,0.5,0.39), GOLD, 0.65 if z > 0 else 0.14)
		for z in [-3.1,-1.7,1.6]:
			rod(self, Vector3(side*1.44,1.4,z), Vector3(side*1.6,0.74,z), 0.021, LINEN)
			round_piece(self, Vector3(side*1.6,0.66,z), Vector3(0.29,0.7,0.29), DARK)
		for x in [-0.74,0.0,0.74]:
			box(self, Vector3(x,2.15,0.42+side*1.26), Vector3(0.64,0.6,0.07), DARK)
			box(self, Vector3(x,2.15,0.42+side*1.31), Vector3(0.52,0.48,0.04), GOLD, 0.75)
	box(self, Vector3(0,2.55,0.42), Vector3(2.55,0.15,2.94), TEAL)
	post(self, Vector3(0.58,2.97,0), 0.18,0.73,DARK)
	post(self, Vector3(0.58,3.36,0), 0.23,0.1,BRASS)
	post(self, Vector3(0,3.09,-1.38),0.085,4.2,WOOD,0.05)
	rod(self,Vector3(-1,4.63,-1.38),Vector3(1,4.63,-1.38),0.047,WOOD)
	for side in [-1,1]:
		rod(self,Vector3(0,5.02,-1.38),Vector3(side*1.25,1.35,-3.4),0.018,DARK)
		rod(self,Vector3(0,4.9,-1.38),Vector3(side*0.52,1.78,3.86),0.018,DARK)
	round_piece(self,Vector3(0,5.23,-1.38),Vector3.ONE*0.16,GOLD,2.0)
	engine = group(self, Vector3(0,1.12,-2.46))
	box(engine,Vector3.ZERO,Vector3(1.1,0.34,1.2),DARK)
	for i in 5:
		box(engine,Vector3(0,0.21,-0.42+i*0.21),Vector3(0.8,0.18,0.1),TEAL)
	var cover := box(engine,Vector3(0,0.33,0),Vector3(1.16,0.12,1.25),WOOD)
	if beached:
		cover.position = Vector3(0.58,0.76,0)
		cover.rotation.z = 1.32
	gangway = group(self,Vector3(-1.44,1.35,-2.1))
	gangway.name = "Gangway"
	gangway.rotation.z = 0.17
	for i in 14:
		box(gangway,Vector3(-0.1-i*0.2,0,0),Vector3(0.19,0.09,1.05),WOOD.lightened(0.04*(i%3)))
	for side in [-1,1]:
		box(gangway,Vector3(-1.4,-0.06,side*0.45),Vector3(2.85,0.12,0.09),DARK)
		for x in [-0.1,-1.4,-2.7]:
			post(gangway,Vector3(x,0.41,side*0.49),0.034,0.82,WOOD)
		rod(gangway,Vector3(-0.1,0.79,side*0.49),Vector3(-2.7,0.79,side*0.49),0.025,LINEN)
	gangway.visible = not beached
