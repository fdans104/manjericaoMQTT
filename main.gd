extends Control
# main.gd

@onready var label_planta_humididade : Label = %Label_Planta_Humidity
@onready var richtextlabel_manjericao_fala : RichTextLabel = %RTX_Fala_Manjericao
@onready var mqtt : Node = $MQTT
@onready var manjericaoSprite : AnimatedSprite2D = %AnimatedSprite2D
@onready var editor_humi_max : LineEdit = %LineEditHumiMaxima
@onready var editor_humi_min : LineEdit = %LineEditHumiMinima

const BROKER_URL = "ws://broker.hivemq.com:8000/mqtt"
const TOPICO_HUMIDADE = "projeto_planta_feliz/godot/sensor/humidade"

# BANCO DE FALAS ORGANIZADO

# Estado: Ideal
const FALAS_IDEAL = [
	"A umidade está perfeita! Sem reclamações! :)",
	"Estou de boa!",
	"Não precisa se preocupar, tudo bem por aqui!"
]

# Estado: Molhado Moderado
const FALAS_MOLHADO_MODERADO = [
	"Está um pouco molhado demais por aqui!",
	"Vai com calma aí na água!"
]

# Estado: Molhado Crítico 
const FALAS_MOLHADO_CRITICO = [
	"Estou afogando!!!",
	"Quanta água! Desse jeito minhas raízes vão apodrecer!"
]

# Estado: Seco Moderado
const FALAS_SECO_MODERADO = [
	"Um pouco de água cairia bem!",
	"Minha terra está começando a esturricar..."
]

# Estado: Seco Crítico
const FALAS_SECO_CRITICO = [
	"Águ... água.. por favor...",
	"Que sede extrema! Preciso de água urgente!"
]

func _ready():
	label_planta_humididade.text = "A conectar ao HiveMQ..."
	label_planta_humididade.add_theme_color_override("font_color", Color.WHITE)
	richtextlabel_manjericao_fala.text = "Zzz..."
	
	# Valores iniciais padrão exibidos nas caixas de texto
	editor_humi_min.text = "40"
	editor_humi_max.text = "65"
	
	mqtt.set_process(true)
	mqtt.received_message.connect(_on_mqtt_message)
	mqtt.broker_connected.connect(_on_broker_connected)
	mqtt.broker_connection_failed.connect(_on_broker_connection_failed)
	mqtt.broker_disconnected.connect(_on_broker_disconnected)
	
	mqtt.connect_to_broker(BROKER_URL)

func _on_broker_connected():
	label_planta_humididade.text = "Conectado! Aguardando o Manjericão..."
	mqtt.subscribe(TOPICO_HUMIDADE)

func _on_mqtt_message(topic: String, message: String):
	if topic == TOPICO_HUMIDADE:
		var humidade = message.to_float()
		atualizar_estado_manjericao(humidade)

func atualizar_estado_manjericao(valor_humidade: float):
	label_planta_humididade.text = "Humidade: " + str(valor_humidade) + "%"
	
	# Pega os valores atuais que estão digitados na tela da Godot
	# Se estiver vazio ou inválido, assume 40 e 65 como segurança
	var limite_minimo = editor_humi_min.text.to_float() if editor_humi_min.text.is_valid_float() else 40.0
	var limite_maximo = editor_humi_max.text.to_float() if editor_humi_max.text.is_valid_float() else 65.0
	
	# Define a linha de criticidade baseado no que o usuário escolheu
	var critico_seco = limite_minimo - 15.0      # Ex: se o mínimo é 40, o crítico vira abaixo de 25
	var critico_molhado = limite_maximo + 15.0   # Ex: se o máximo é 65, o crítico vira acima de 80
	
	# === LÓGICA DE ESTADOS DINÂMICA ===
	
	# 1. ESTADO: SECO CRÍTICO
	if valor_humidade < critico_seco:
		definir_estado("seco", Color.RED, FALAS_SECO_CRITICO.pick_random())
		
	# 2. ESTADO: SECO MODERADO
	elif valor_humidade >= critico_seco and valor_humidade < limite_minimo:
		definir_estado("seco", Color.DARK_RED, FALAS_SECO_MODERADO.pick_random())
		
	# 3. ESTADO: IDEAL
	elif valor_humidade >= limite_minimo and valor_humidade <= limite_maximo:
		definir_estado("ideal", Color.GREEN, FALAS_IDEAL.pick_random())
		
	# 4. ESTADO: MOLHADO MODERADO
	elif valor_humidade > limite_maximo and valor_humidade <= critico_molhado:
		definir_estado("molhado", Color.CYAN, FALAS_MOLHADO_MODERADO.pick_random())
		
	# 5. ESTADO: MOLHADO CRÍTICO
	else:
		definir_estado("molhado", Color.BLUE, FALAS_MOLHADO_CRITICO.pick_random())

func definir_estado(animacao: String, cor: Color, fala: String):
	#TROCANDO ANIMAÇÃO:
	if manjericaoSprite.sprite_frames.has_animation(animacao):
		manjericaoSprite.play(animacao)
		
	label_planta_humididade.add_theme_color_override("font_color", cor)
	richtextlabel_manjericao_fala.add_theme_color_override("default_color", cor)
	
	# Faz o balão exibir a fala escolhida
	richtextlabel_manjericao_fala.text = fala

func _on_broker_connection_failed():
	label_planta_humididade.text = "Erro de Conexão!"
	label_planta_humididade.add_theme_color_override("font_color", Color.RED)

func _on_broker_disconnected():
	label_planta_humididade.text = "Desconectado."
	label_planta_humididade.add_theme_color_override("font_color", Color.GRAY)
