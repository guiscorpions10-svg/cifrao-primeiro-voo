extends Node
## Sistema de missão genérico: objetivos em sequência, estado, recompensa.
## A lógica de condição vive aqui; quem tem o player é a rua, que chama evaluate().

signal started(mission: Dictionary)
signal objective_changed(index: int, objective: Dictionary)
signal completed(mission: Dictionary)
signal failed(reason: String)

enum State { IDLE, RUNNING, DONE, FAILED }

## M01 — Primeiro Voo (docs/roteiro/05-missoes.md):
## ignição -> voo rasante até o telhado do bar da Cleide -> pouso -> volta.
## O cabo de 13,8 kV e a mensagem do Espinela entram como falas no caminho.
var MISSIONS := {
	"m01": {
		"id": "m01",
		"name": "PRIMEIRO VOO",
		"chapter": "M01 · CAPÍTULO 1",
		"reward": 1200,
		"home": Vector3(0, 1.2, 12),
		"objectives": [
			{
				"id": "takeoff",
				"text": "Decole da rua",
				"hint": "Segure ESPAÇO e suba. O tanque drena pairado.",
				"type": "takeoff",
				"pos": Vector3(0, 1.2, 12),
				"radius": 0.0
			},
			{
				"id": "reach",
				"text": "Voe até o telhado do bar da Cleide",
				"hint": "Inclina para frente e voa rasante. Cuidado com o cabo.",
				"type": "reach",
				"pos": Vector3(9.5, 8.3, -6.0),
				"radius": 8.0
			},
			{
				"id": "land",
				"text": "Pouse no alvo",
				"hint": "E corta o motor e desce devagar.",
				"type": "land",
				"pos": Vector3(9.5, 8.3, -6.0),
				"radius": 6.0
			},
			{
				"id": "return",
				"text": "Volte para a oficina",
				"hint": "A Cleide tá olhando. Não cai.",
				"type": "return",
				"pos": Vector3(0, 1.2, 12),
				"radius": 10.0
			}
		]
	}
}


## M02, M03 e M04 (docs/roteiro/05-missoes.md). Os tipos novos:
## "interact" = chegar perto e apertar E (ação com nome fixo, ver notify_action).
## A posição de cada objetivo é a mesma do ponto de interação da torre.
const M02 := {
	"id": "m02",
	"name": "O COFRE DO 74º",
	"chapter": "M02 · CAPÍTULO 1",
	"reward": 46500,
	"minutes": 25,
	"requires": "m01",
	"home": Vector3(0, 1.2, 12),
	"objectives": [
		{
			"id": "tower",
			"text": "Vá até a Torre Sovereign",
			"hint": "Garagem na face sul. O CLÁUDIO abriu o canal da portaria.",
			"type": "reach",
			"pos": Vector3(0, 1.4, -30.0),
			"radius": 7.0
		},
		{
			"id": "gate",
			"text": "Corte a energia do portão de serviço",
			"hint": "Chegue perto do portão e aperte E. O propulsor faz a faísca.",
			"type": "interact",
			"action": "gate",
			"pos": Vector3(0, 1.2, -38.4),
			"radius": 5.0
		},
		{
			"id": "climb",
			"text": "Suba pelo vão até o 74º andar",
			"hint": "Voo pairado dentro do prédio. Furtivo gasta menos, Ágil chega antes, Pesado faz barulho.",
			"type": "reach",
			"pos": Vector3(0, 61.2, -46.0),
			"radius": 7.0
		},
		{
			"id": "vault",
			"text": "Abra o cofre atrás do quadro",
			"hint": "Aperte E junto ao cofre. O método muda com a armadura.",
			"type": "interact",
			"action": "vault",
			"pos": Vector3(0, 61.2, -51.2),
			"radius": 5.0
		},
		{
			"id": "out",
			"text": "Saia da torre com o dinheiro",
			"hint": "Desça pelo vão e volte para a rua.",
			"type": "return",
			"pos": Vector3(0, 1.2, -32.0),
			"radius": 9.0
		}
	]
}

const M03 := {
	"id": "m03",
	"name": "VENTILAÇÃO",
	"chapter": "M03 · CAPÍTULO 1",
	"reward": 1800,
	"minutes": 20,
	"requires": "m02",
	"home": Vector3(0, 1.2, 12),
	"objectives": [
		{
			"id": "roof",
			"text": "Volte ao telhado da torre",
			"hint": "O duto fica no topo. Suba com o tanque que sobrou.",
			"type": "reach",
			"pos": Vector3(0, 69.0, -46.0),
			"radius": 8.0
		},
		{
			"id": "vent_in",
			"text": "Entre no duto de ventilação",
			"hint": "Aperte E no alçapão do telhado.",
			"type": "interact",
			"action": "vent_in",
			"pos": Vector3(0, 69.0, -46.0),
			"radius": 5.0
		},
		{
			"id": "listen1",
			"text": "Escute na primeira grade",
			"hint": "Hover baixo e E. Furtivo não faz barulho; Pesado faz.",
			"type": "interact",
			"action": "listen1",
			"pos": Vector3(-2.6, 64.0, -51.0),
			"radius": 4.0
		},
		{
			"id": "listen2",
			"text": "Escute na segunda grade",
			"hint": "O CLÁUDIO está gravando tudo, mesmo o que o senhor não quer ouvir.",
			"type": "interact",
			"action": "listen2",
			"pos": Vector3(0.0, 66.0, -51.0),
			"radius": 4.0
		},
		{
			"id": "listen3",
			"text": "Escute na terceira grade",
			"hint": "A sala do conselho é a última. Depois disso, saia.",
			"type": "interact",
			"action": "listen3",
			"pos": Vector3(2.6, 62.0, -51.0),
			"radius": 4.0
		},
		{
			"id": "vent_out",
			"text": "Saia pelo duto",
			"hint": "Volte ao alçapão do telhado e aperte E.",
			"type": "interact",
			"action": "vent_out",
			"pos": Vector3(0, 69.0, -46.0),
			"radius": 5.0
		}
	]
}

const M04 := {
	"id": "m04",
	"name": "CURTO-CIRCUITO",
	"chapter": "M04 · CAPÍTULO 1",
	"reward": 38000,
	"minutes": 18,
	"requires": "m03",
	"home": Vector3(0, 1.2, 12),
	"objectives": [
		{
			"id": "corridor",
			"text": "Desça até o corredor de laser",
			"hint": "Trinta segundos de bateria. O laser corta o casco.",
			"type": "reach",
			"pos": Vector3(0, 30.2, -46.0),
			"radius": 6.0
		},
		{
			"id": "panel",
			"text": "Corte o laser pelo painel",
			"hint": "Chegue ao painel do outro lado e aperte E.",
			"type": "interact",
			"action": "panel",
			"pos": Vector3(5.6, 30.2, -46.0),
			"radius": 4.0
		},
		{
			"id": "window",
			"text": "Saia pela janela do 12º andar",
			"hint": "Voe pelo vão até a marca verde e atravesse.",
			"type": "reach",
			"pos": Vector3(0, 12.0, -39.0),
			"radius": 5.0
		},
		{
			"id": "ground",
			"text": "Chegue à rua",
			"hint": "Pouse longe do prédio. O CLÁUDIO avisa quando a bateria critica.",
			"type": "return",
			"pos": Vector3(0, 1.2, -30.0),
			"radius": 9.0
		}
	]
}

## M05 roda na oficina (bancada). Os objetivos são botões do painel da bancada,
## não pontos da rua: por isso a posição é a própria bancada.
const M05 := {
	"id": "m05",
	"name": "BANCADA",
	"chapter": "M05 · CAPÍTULO 1",
	"reward": 38000,
	"minutes": 40,
	"requires": "m04",
	"home": Vector3(0, 1.2, 12),
	"objectives": [
		{
			"id": "sell",
			"text": "Venda o plasma ao Nivaldo",
			"hint": "Bancada: trinta e oito mil e nenhuma pergunta.",
			"type": "interact",
			"action": "sell",
			"pos": Vector3(0, 0.9, -3.4),
			"radius": 3.0
		},
		{
			"id": "repair",
			"text": "Conserte as três peças",
			"hint": "Propulsor, visor e chapa do peito. Seis minutos cada.",
			"type": "interact",
			"action": "repair",
			"pos": Vector3(0, 0.9, -3.4),
			"radius": 3.0
		},
		{
			"id": "claudio",
			"text": "Instale a voz plena do CLÁUDIO",
			"hint": "Três parafusos e o limitador sai do módulo.",
			"type": "interact",
			"action": "claudio",
			"pos": Vector3(0, 0.9, -3.4),
			"radius": 3.0
		},
		{
			"id": "pay",
			"text": "Resolva a dívida com o Espinela",
			"hint": "Ele está na porta. Pagar tudo, pagar a parcela ou não pagar.",
			"type": "interact",
			"action": "pay",
			"pos": Vector3(0, 0.9, 4.3),
			"radius": 4.0
		},
		{
			"id": "listen",
			"text": "Ouça a gravação com o CLÁUDIO",
			"hint": "Ele achou um zumbido de sessenta hertz no áudio da torre.",
			"type": "interact",
			"action": "listen",
			"pos": Vector3(0, 0.9, -3.4),
			"radius": 3.0
		}
	]
}

## M06 — a foto. O tipo "photo" é avaliado pela rua: pairar parado dentro da
## marca por seis segundos (o visor trava a imagem).
const M06 := {
	"id": "m06",
	"name": "A FOTO",
	"chapter": "M06 · CAPÍTULO 1",
	"reward": 4500,
	"minutes": 15,
	"requires": "m05",
	"home": Vector3(0, 1.2, 12),
	"objectives": [
		{
			"id": "doca",
			"text": "Voe até a Doca Seca",
			"hint": "Pátio 4, atrás dos contêineres. O tanque vai no limite.",
			"type": "reach",
			"pos": Vector3(46, 8, -50),
			"radius": 12.0
		},
		{
			"id": "breaker",
			"text": "Corte o disjuntor do pátio 4",
			"hint": "A subestação velha. O senhor conhece essa caixa.",
			"type": "interact",
			"action": "breaker",
			"pos": Vector3(52, 1.4, -52),
			"radius": 5.0
		},
		{
			"id": "photo",
			"text": "Fotografe o homem sem a pele holográfica",
			"hint": "Paire parado na marca, sem tremor, até o visor travar.",
			"type": "photo",
			"pos": Vector3(40, 9.5, -64),
			"radius": 8.0
		},
		{
			"id": "post",
			"text": "Poste a foto",
			"hint": "Aperte E. O CLÁUDIO já escreveu a legenda.",
			"type": "interact",
			"action": "post",
			"pos": Vector3(40, 9.5, -64),
			"radius": 8.0
		},
		{
			"id": "out",
			"text": "Volte para a rua",
			"hint": "O comboio abriu fogo. Não fique parado.",
			"type": "return",
			"pos": Vector3(0, 1.2, 12),
			"radius": 10.0
		}
	]
}

## M07 — interceptação. O tipo "missiles" é avaliado pela rua: os três mísseis
## precisam ser abatidos ou desviados antes de chegar ao alvo.
const M07 := {
	"id": "m07",
	"name": "RESPOSTA",
	"chapter": "M07 · CAPÍTULO 1",
	"reward": 6200,
	"minutes": 20,
	"requires": "m06",
	"home": Vector3(0, 1.2, 12),
	"objectives": [
		{
			"id": "doca",
			"text": "Voe até a Doca Seca",
			"hint": "Três assinaturas de voo saíram de lá, baixas e lentas.",
			"type": "reach",
			"pos": Vector3(46, 8, -50),
			"radius": 12.0
		},
		{
			"id": "missiles",
			"text": "Abata os três mísseis",
			"hint": "Escola, posto e transformador. Q atira; o corpo também derruba.",
			"type": "missiles",
			"pos": Vector3(0, 10, -10),
			"radius": 0.0
		},
		{
			"id": "out",
			"text": "Volte para a rua",
			"hint": "O bairro viu. A Cleide filmou do bar.",
			"type": "return",
			"pos": Vector3(0, 1.2, 12),
			"radius": 10.0
		}
	]
}

## M08 — delegacia. Sem combate: o jogador escolhe quais provas mostrar.
## O tipo "evidence" abre o painel da recepção; "protocol" fecha o registro.
const M08 := {
	"id": "m08",
	"name": "DELEGACIA",
	"chapter": "M08 · CAPÍTULO 1",
	"reward": 0,
	"reward_note": "PROTOCOLO 4471-B",
	"minutes": 15,
	"requires": "m07",
	"home": Vector3(0, 1.2, 12),
	"objectives": [
		{
			"id": "dp",
			"text": "Vá ao 4º Distrito Policial",
			"hint": "Estacionamento nos fundos. Sem arma, sem ameaça.",
			"type": "reach",
			"pos": Vector3(-44, 6, -40),
			"radius": 10.0
		},
		{
			"id": "reception",
			"text": "Mostre a prova à delegada Mara",
			"hint": "Aperte E na recepção e escolha o que mostrar. A placa de plasma é a que fala.",
			"type": "interact",
			"action": "reception",
			"pos": Vector3(-44, 1.4, -44),
			"radius": 5.0
		},
		{
			"id": "protocol",
			"text": "Pegue o número de protocolo",
			"hint": "A delegada vai encaminhar para análise. Aperte E no balcão.",
			"type": "interact",
			"action": "protocol",
			"pos": Vector3(-44, 1.4, -44),
			"radius": 5.0
		},
		{
			"id": "out",
			"text": "Saia da delegacia",
			"hint": "A rádio da polícia passa a tocar no HUD a partir de agora.",
			"type": "return",
			"pos": Vector3(0, 1.2, 12),
			"radius": 10.0
		}
	]
}

## M09 — meia-noite. Três frentes abertas, o jogador alcança duas.
## O tipo "fronts" é avaliado pela rua: duas frentes resolvidas fecham a missão.
const M09 := {
	"id": "m09",
	"name": "MEIA-NOITE",
	"chapter": "M09 · CAPÍTULO 1",
	"reward": 0,
	"reward_note": "A CIDADE VIU",
	"minutes": 22,
	"requires": "m08",
	"home": Vector3(0, 1.2, 12),
	"objectives": [
		{
			"id": "fronts",
			"text": "Cubra duas das três frentes",
			"hint": "Escola, subestação ou doca. A terceira vai acontecer.",
			"type": "fronts",
			"pos": Vector3(0, 18, -20),
			"radius": 0.0
		},
		{
			"id": "out",
			"text": "Volte para a rua",
			"hint": "A cidade viu. E o senhor carrega a frente que faltou.",
			"type": "return",
			"pos": Vector3(0, 1.2, 12),
			"radius": 10.0
		}
	]
}

## M10 — sobrecarga. O tipo "boss" é avaliado pela rua: o exoesqueleto do homem
## tem que cair. A luta é o objetivo; a cena final fecha o capítulo.
const M10 := {
	"id": "m10",
	"name": "SOBRECARGA",
	"chapter": "M10 · CAPÍTULO 1",
	"reward": 0,
	"reward_note": "CAPÍTULO 1 CONCLUÍDO",
	"minutes": 46,
	"requires": "m09",
	"home": Vector3(0, 1.2, 12),
	"objectives": [
		{
			"id": "bank",
			"text": "Voe até o Banco na Avenida Corretora",
			"hint": "Escadaria do Banco Cifrão. A costura está aberta em cima do prédio.",
			"type": "reach",
			"pos": Vector3(-34, 3.0, 12),
			"radius": 13.0
		},
		{
			"id": "boss",
			"text": "Derrube o exoesqueleto",
			"hint": "Q atira. Voe acima de 3 m quando ele bater no chão. O tanque é a sua vida.",
			"type": "boss",
			"pos": Vector3(-34, 2.0, 36),
			"radius": 0.0
		}
	]
}

func _init() -> void:
	MISSIONS["m02"] = M02
	MISSIONS["m03"] = M03
	MISSIONS["m04"] = M04
	MISSIONS["m05"] = M05
	MISSIONS["m06"] = M06
	MISSIONS["m07"] = M07
	MISSIONS["m08"] = M08
	MISSIONS["m09"] = M09
	MISSIONS["m10"] = M10


var state: State = State.IDLE
var mission: Dictionary = {}
var index := 0
var fail_reason := ""


func is_running() -> bool:
	return state == State.RUNNING


func objective() -> Dictionary:
	if mission.is_empty():
		return {}
	var objs: Array = mission["objectives"]
	if index < 0 or index >= objs.size():
		return {}
	return objs[index]


func objective_position() -> Vector3:
	var o := objective()
	return o.get("pos", Vector3.ZERO)


func distance_to_objective(from: Vector3) -> float:
	var o := objective()
	if o.is_empty():
		return 0.0
	return from.distance_to(o.get("pos", from))


func start(id: String = "m01") -> void:
	if state == State.RUNNING:
		return
	if not MISSIONS.has(id):
		return
	# cópia própria: a missão pode ajustar minutos no início (estilo, dívida)
	mission = (MISSIONS[id] as Dictionary).duplicate(true)
	index = 0
	fail_reason = ""
	state = State.RUNNING
	started.emit(mission)
	objective_changed.emit(index, objective())
	Claudio.say(String(mission["id"]) + "_ignite", true, true)


func restart() -> void:
	var id := String(mission.get("id", "m01"))
	state = State.IDLE
	index = 0
	start(id)


func complete() -> void:
	if state != State.RUNNING:
		return
	state = State.DONE
	var reward := int(mission.get("reward", 0))
	GameState.award_mission(reward)
	GameState.complete_mission(String(mission.get("id", "")))
	GameState.advance(int(mission.get("minutes", 0)))
	completed.emit(mission)
	Claudio.say(String(mission["id"]) + "_done", true, true)
	GameState.save_game()


func fail(reason: String) -> void:
	if state != State.RUNNING:
		return
	state = State.FAILED
	fail_reason = reason
	failed.emit(reason)
	Claudio.say(String(mission["id"]) + "_fail", true, true)


func abandon() -> void:
	state = State.IDLE
	mission = {}
	index = 0


func _advance() -> void:
	index += 1
	var objs: Array = mission["objectives"]
	if index >= objs.size():
		complete()
		return
	objective_changed.emit(index, objective())
	_announce(index)


func _announce(i: int) -> void:
	Claudio.say("%s_step%d" % [String(mission.get("id", "m01")), i], true, true)


## Avanço pedido por quem tem a condição (foto travada, mísseis resolvidos).
func advance_objective() -> void:
	if state == State.RUNNING:
		_advance()


## Ação de interação concluída (portão, cofre, grade, painel). Só avança se a
## ação for a do objetivo atual.
func notify_action(action: String) -> bool:
	if state != State.RUNNING:
		return false
	var o := objective()
	if o.is_empty() or String(o.get("type", "")) != "interact":
		return false
	if String(o.get("action", "")) != action:
		return false
	_advance()
	return true


## Missão liberada? (a anterior está no save)
func is_unlocked(id: String) -> bool:
	if not MISSIONS.has(id):
		return false
	var req := String(MISSIONS[id].get("requires", ""))
	return req == "" or GameState.is_mission_done(req)


## Chamado todo frame pela rua. Só avança quando a condição do objetivo atual
## é satisfeita — e só uma vez por objetivo.
func evaluate(player: ArmorPlayer) -> void:
	if state != State.RUNNING or player == null:
		return
	var o := objective()
	if o.is_empty():
		return
	var target: Vector3 = o.get("pos", player.global_position)
	var flat := Vector2(player.global_position.x - target.x, player.global_position.z - target.z).length()
	var height_ok := absf(player.global_position.y - target.y) < 3.5

	match String(o["type"]):
		"takeoff":
			if player.flying:
				_advance()
		"reach":
			if flat < float(o["radius"]) and height_ok:
				_advance()
		"land":
			if flat < float(o["radius"]) and player.is_on_floor() and not player.flying:
				_advance()
		"return":
			if flat < float(o["radius"]) and player.is_on_floor() and not player.flying:
				_advance()
