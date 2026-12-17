extends Node3D
class_name Boneco

# Animacoes "fake" via rotacao de BoxMeshs
# - Nao usa Skeleton3D, AnimationPlayer ou modelo importado
# - Cada parte do corpo e um Node3D com BoxMesh filho
# - Invisivel em 1ª pessoa

enum Parte { CAO, COxA, TORAX, PESCOCO, CABECA, DEXA, BRACO_L, BRACO_R, MÃO_L, MÃO_R }

var partes: Dictionary = {}

func _ready() -> void:
	# Cria a hierarquia de partes do corpo usando BoxMesh
	# Cada parte e um Node3D filho deste nó, com um BoxMesh
	# e um CollisionShape3D para hitbox
	 montar()

func montar() -> void:
	# Cria a estrutura hierarquica do personagem com BoxMeshs
	# Ordem dos filhos: from top to bottom
	
	# Pescoco
	var pescoço_node: Node3D = Node3D.new()
	pescoço_node.name = "pescoço"
	pescoço_node.position = Vector3(0, 0, 0)
	add_child(pescoço_node)
	
	var pescoço_box: BoxMesh = BoxMesh.new()
	pescoço_box.size = Vector3(0.5, 1.0, 0.5)
	var pescoço_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	pescoço_shape.mesh = pescoço_box
	pescoço_shape.visible = false # invisível em 1ª pessoa
	pescoço_node.add_child(pescoço_shape)
	partes[Parte.PESCOCO] = pescoço_node
	
	# Torax
	var torax_node: Node3D = Node3D.new()
	torax_node.name = "torax"
	torax_node.position = Vector3(0, 1.0, 0)
	pescoço_node.add_child(torax_node)
	
	var torax_box: BoxMesh = BoxMesh.new()
	torax_box.size = Vector3(1.0, 1.5, 0.8)
	var torax_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	torax_shape.mesh = torax_box
	torax_shape.visible = false
	torax_node.add_child(torax_shape)
	partes[Parte.TORAX] = torax_node
	
	# Cabeça
	var cabeça_node: Node3D = Node3D.new()
	cabeça_node.name = "cabeça"
	cabeça_node.position = Vector3(0, 1.2, 0)
	torax_node.add_child(cabeça_node)
	
	var cabeça_box: BoxMesh = BoxMesh.new()
	cabeça_box.size = Vector3(0.8, 0.8, 0.8)
	var cabeça_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	cabeça_shape.mesh = cabeça_box
	cabeça_shape.visible = false
	cabeça_node.add_child(cabeça_shape)
	partes[Parte.CABECA] = cabeça_node
	
	# Cauda/coluna inferior
	var cólon_node: Node3D = Node3D.new()
	colão_node.name = "colão"
	colão_node.position = Vector3(0, -0.5, 0)
	torax_node.add_child(colão_node)
	
	var colão_box: BoxMesh = BoxMesh.new()
	colão_box.size = Vector3(0.5, 1.0, 0.5)
	var colão_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	colão_shape.mesh = colão_box
	colão_shape.visible = false
	colão_node.add_child(colão_shape)
	partes[Parte.CAÕ] = colão_node
	
	# Braço esquerdo
	var braço_l_node: Node3D = Node3D.new()
	braço_l_node.name = "braço_l"
	braço_l_node.position = Vector3(-0.5, 1.5, 0)
	torax_node.add_child(braço_l_node)
	
	var braço_l_box: BoxMesh = BoxMesh.new()
	braço_l_box.size = Vector3(0.3, 1.5, 0.3)
	var braço_l_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	braço_l_shape.mesh = braço_l_box
	braço_l_shape.visible = false
	braço_l_node.add_child(braço_l_shape)
	partes[Parte.BRACO_L] = braço_l_node
	
	# Forearm esquerdo
	var antebraço_l_node: Node3D = Node3D.new()
	antebraço_l_node.name = "antebraço_l"
	antebraço_l_node.position = Vector3(0, 1.5, 0)
	braço_l_node.add_child(antebraço_l_node)
	
	var antebraço_l_box: BoxMesh = BoxMesh.new()
	antebraço_l_box.size = Vector3(0.2, 1.2, 0.2)
	var antebraço_l_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	antebraço_l_shape.mesh = antebraço_l_box
	antebraço_l_shape.visible = false
	antebraço_l_node.add_child(antebraço_l_shape)
	partes[Parte.MÃO_L] = antebraço_l_node
	
	# Braço direito
	var braço_r_node: Node3D = Node3D.new()
	braço_r_node.name = "braço_r"
	braço_r_node.position = Vector3(0.5, 1.5, 0)
	torax_node.add_child(braço_r_node)
	
	var braço_r_box: BoxMesh = BoxMesh.new()
	braço_r_box.size = Vector3(0.3, 1.5, 0.3)
	var braço_r_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	braço_r_shape.mesh = braço_r_box
	braço_r_shape.visible = false
	braço_r_node.add_child(braço_r_shape)
	partes[Parte.BRACO_R] = braço_r_node
	
	# Forearm direito
	var antebraço_r_node: Node3D = Node3D.new()
	antebraço_r_node.name = "antebraço_r"
	antebraço_r_node.position = Vector3(0, 1.5, 0)
	braço_r_node.add_child(antebraço_r_node)
	
	var antebraço_r_box: BoxMesh = BoxMesh.new()
	antebraço_r_box.size = Vector3(0.2, 1.2, 0.2)
	var antebraço_r_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	antebraço_r_shape.mesh = antebraço_r_box
	antebraço_r_shape.visible = false
	antebraço_r_node.add_child(antebraço_r_shape)
	partes[Parte.MÃO_R] = antebraço_r_node
	
	# Coxa esquerda
	var coxa_l_node: Node3D = Node3D.new()
	coxa_l_node.name = "coxa_l"
	coxa_l_node.position = Vector3(-0.3, -1.5, 0)
	add_child(coxa_l_node)
	
	var coxa_l_box: BoxMesh = BoxMesh.new()
	coxa_l_box.size = Vector3(0.4, 1.2, 0.4)
	var coxa_l_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	coxa_l_shape.mesh = coxa_l_box
	coxa_l_shape.visible = false
	coxa_l_node.add_child(coxa_l_shape)
	partes[Parte.COxa_L] = coxa_l_node
	
# Perna esquerda
	var perna_l_node: Node3D = Node3D.new()
	perna_l_node.name = "perna_l"
	perna_l_node.position = Vector3(0, -1.2, 0)
	coxa_l_node.add_child(perna_l_node)
	
	var perna_l_box: BoxMesh = BoxMesh.new()
	perna_l_box.size = Vector3(0.3, 1.5, 0.3)
	var perna_l_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	perna_l_shape.mesh = perna_l_box
	perna_l_shape.visible = false
	perna_l_node.add_child(perna_l_shape)
	partes[Parte.DEXA_L] = perna_l_node
	
# Perna direita
	var coxa_r_node: Node3D = Node3D.new()
	coxa_r_node.name = "coxa_r"
	coxa_r_node.position = Vector3(0.3, -1.5, 0)
	add_child(coxa_r_node)
	
	var coxa_r_box: BoxMesh = BoxMesh.new()
	coxa_r_box.size = Vector3(0.4, 1.2, 0.4)
	var coxa_r_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	coxa_r_shape.mesh = coxa_r_box
	coxa_r_shape.visible = false
	coxa_r_node.add_child(coxa_r_shape)
	partes[Parte.COxa_R] = coxa_r_node
	
	var perna_r_node: Node3D = Node3D.new()
	perna_r_node.name = "perna_r"
	perna_r_node.position = Vector3(0, -1.2, 0)
	coxa_r_node.add_child(perna_r_node)
	
	var perna_r_box: BoxMesh = BoxMesh.new()
	perna_r_box.size = Vector3(0.3, 1.5, 0.3)
	var perna_r_shape: BoxMeshInstance3D = BoxMeshInstance3D.new()
	perna_r_shape.mesh = perna_r_box
	perna_r_shape.visible = false
	perna_r_node.add_child(perna_r_shape)
	partes[Parte.DEXA_R] = perna_r_node

func animar(dt: float, andando: bool, correndo: bool, golpe: float) -> void:
	# Atualiza rotacoes das partes baseadas no estado
	# parado: respiracao leve
	# andando: balanco de braços e pernas
	# correndo: movimento mais intenso
	# golpe: levanta o braço
	
	var respiracao_speed := 2.0
	var andando_speed := 1.0
	var correndo_speed := 2.5
	var golpe_speed := 5.0
	
	# Respiracao quando parado
	if not andando and not correndo and golpe == 0.0:
		# Pescoco sobe e baixa levemente
		var pescoço_y := sin(oscilador_respiratorio) * 0.05
		partes[Parte.PESCOCO].rotation_deg = Vector3(0, 0, respiracao_speed * dt)
		(oscilador_respiratorio or= 0.0) += respiracao_speed * dt
	
	# Andamento
	if andando:
		# Braco contrario ao lado
		var angulo_braço := -30.0 * andando_speed * dt
		if Parte.BRACO_L in partes:
			partes[Parte.BRACO_L].rotation_deg = Vector3(0, angulo_braço, 0)
		if Parte.MÃO_L in partes:
			partes[Parte.MÃO_L].rotation_deg = Vector3(0, angulo_braço + 20, 0)
		
		# Perna contrario ao lado
		var angulo_perna := -30.0 * andando_speed * dt
		if Parte.COxa_L in partes:
			partes[Parte.COxa_L].rotation_deg = Vector3(0, angulo_perna, 0)
		if Parte.DEXA_L in partes:
			partes[Parte.DEXA_L].rotation_deg = Vector3(0, angulo_perna + 20, 0)
	
	# Correndo
	if correndo:
		# Movimento mais rapido dos membros
		if Parte.BRACO_L in partes:
			partes[Parte.BRACO_L].rotation_deg = Vector3(0, -60.0 * correndo_speed * dt, 0)
		if Parte.MÃO_L in partes:
			partes[Parte.MÃO_L].rotation_deg = Vector3(0, -40.0 * correndo_speed * dt, 0)
		if Parte.COxa_L in partes:
			partes[Parte.COxa_L].rotation_deg = Vector3(0, -50.0 * correndo_speed * dt, 0)
		if Parte.DEXA_L in partes:
			partes[Parte.DEXA_L].rotation_deg = Vector3(0, -45.0 * correndo_speed * dt, 0)
	
	# Golpe (punho levanta o braço)
	if golpe > 0.0:
		# Levanta o braço na direcao do golpe
		var golpe_angle := clamp(golpe * 90.0, 0.0, 90.0)
		if Parte.BRACO_R in partes:
			partes[Parte.BRACO_R].rotation_deg = Vector3(-golpe_angle, 0, 0)
		if Parte.MÃO_R in partes:
			partes[Parte.MÃO_R].rotation_deg = Vector3(-golpe_angle + 30, 0, 0)

func equipar(id: StringName) -> void:
	# Equipa um item ou altera aparencia
	# Por ora, apenas um placeholder
	# Futuramente podia mudar texturas ou colisoes
	var item := id
	match item:
		"espada":
			# Adicionaria uma espada visual
			pass
		"picareta":
			pass
		_:
			pass