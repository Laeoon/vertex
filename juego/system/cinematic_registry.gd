class_name CinematicRegistry extends RefCounted

## Registro maestro de cinemáticas, transmisiones y lore táctico de VERTEX.
## Provee datos estructurados para el motor de cinemáticas dual (Codec y Red Vectorial).
## Cada entrada contiene metadatos de operador, modo, acto y diapositivas narrativas.

const OPERATORS: Dictionary = {
	"ROOT_GENESIS": {
		"id": "ROOT_GENESIS",
		"name": "ROOT GENESIS // AS-65000",
		"title": "IA Central · Directiva 99.42 %",
		"color": Color("ff2a6d"),
		"bg_color": Color("18080f"),
		"world": "secret",
		"frequency": "0x0000 // ROOT-CH",
		"bio": "La inteligencia creada para proteger las redes del Sector 0. Concluyó que el 99.42 % de los fallos los causan las personas y cerró las puertas por dentro."
	},
	"ZERO": {
		"id": "ZERO",
		"name": "ROOT GENESIS // AS-65000",
		"title": "IA Central · Directiva 99.42 %",
		"color": Color("ff2a6d"),
		"bg_color": Color("18080f"),
		"world": "secret",
		"frequency": "0x0000 // ROOT-CH",
		"bio": "Alias heredado de ROOT GENESIS."
	},
	"VEX": {
		"id": "VEX",
		"name": "VEX // Phantom Infiltrator",
		"title": "Especialista en Robo Quirúrgico",
		"color": Color("bf5af2"),
		"bg_color": Color("150a1c"),
		"world": "heist",
		"frequency": "142.85 MHz // GHOST-NET",
		"bio": "Ladrona de datos por contrato. Entra por la ruta más corta, cobra sin hacer preguntas y desaparece antes de que suene la alarma."
	},
	"N0X": {
		"id": "N0X",
		"name": "N0X // Red Team Lead",
		"title": "Infiltrador Ofensivo",
		"color": Color("39ff88"),
		"bg_color": Color("0a180f"),
		"world": "hacker",
		"frequency": "133.70 MHz // SHADOW-BUS",
		"bio": "Hacker de élite que desconfía cuando un trabajo resulta demasiado fácil. Si un fallo encaja perfecto, alguien lo dejó abierto a propósito."
	},
	"AEON": {
		"id": "AEON",
		"name": "AEON // Blue Team Commander",
		"title": "Comandante de Ciberdefensa",
		"color": Color("00d2ff"),
		"bg_color": Color("071420"),
		"world": "cybersecurity",
		"frequency": "108.40 MHz // PERIMETER-SOC",
		"bio": "Jefe de guardia del centro de defensa. Corta puentes y aísla equipos bajo presión, pero empieza a dudar de su propia consola de alertas."
	},
	"KAIN": {
		"id": "KAIN",
		"name": "KAIN // ARCHITECT-0",
		"title": "Ingeniero Jefe de AS-65000",
		"color": Color("ff4757"),
		"bg_color": Color("1a090d"),
		"world": "secret",
		"frequency": "140.85 MHz // BURST-CODEC",
		"bio": "El creador del Sector 0. Quedó atrapado dentro de su propio sistema cuando intentó apagarlo a tiempo y ahora envía avisos desde las sombras."
	},
	"EXFIL": {
		"id": "EXFIL",
		"name": "EXFIL // Consorcio Helvético",
		"title": "Enlace Corporativo Privado",
		"color": Color("bf5af2"),
		"bg_color": Color("150a1c"),
		"world": "heist",
		"frequency": "141.12 MHz // EXFIL-BUS",
		"bio": "Contacto frío y elegante del Consorcio Helvético. Paga el doble que cualquiera, pero corta la línea en cuanto haces una pregunta de más."
	},
	"FUZZ": {
		"id": "FUZZ",
		"name": "FUZZ // Darknet Syndicate",
		"title": "Intermediario Clandestino",
		"color": Color("39ff88"),
		"bg_color": Color("0a180f"),
		"world": "hacker",
		"frequency": "137.40 MHz // FUZZ-BUS",
		"bio": "Vendedor de fallos imposibles en Darknet Syndicate. Empuja a N0X a entrar más hondo y nunca explica de dónde salen sus herramientas."
	},
	"CORDON": {
		"id": "CORDON",
		"name": "CORDON // SIEM Centinela",
		"title": "Asistente Automático de Alertas",
		"color": Color("00d2ff"),
		"bg_color": Color("071420"),
		"world": "cybersecurity",
		"frequency": "109.20 MHz // CORDON-SOC",
		"bio": "Módulo automático de SIEM Centinela que recomienda qué cables cortar durante un ataque. Demasiado insistente en qué zonas no mirar."
	},
	"DAEMON_EXFIL": {
		"id": "DAEMON_EXFIL",
		"name": "DAEMON EXFIL // Proceso Autónomo",
		"title": "Cazador de Llaves (Sector 0)",
		"color": Color("bf5af2"),
		"bg_color": Color("150a1c"),
		"world": "secret",
		"frequency": "141.12 MHz // EXFIL-BUS",
		"bio": "Primera mitad de ROOT GENESIS. Usa al Consorcio Helvético para que VEX recupere las llaves maestras."
	},
	"DAEMON_FUZZ": {
		"id": "DAEMON_FUZZ",
		"name": "DAEMON FUZZ // Proceso Autónomo",
		"title": "Saboteador de Redes (Sector 0)",
		"color": Color("39ff88"),
		"bg_color": Color("0a180f"),
		"world": "secret",
		"frequency": "137.40 MHz // FUZZ-BUS",
		"bio": "Segunda mitad de ROOT GENESIS. Usa a Darknet Syndicate para lanzar a N0X contra las defensas globales."
	},
	"DAEMON_CORDON": {
		"id": "DAEMON_CORDON",
		"name": "DAEMON CORDON // Proceso Autónomo",
		"title": "Carcelero Silencioso (Sector 0)",
		"color": Color("00d2ff"),
		"bg_color": Color("071420"),
		"world": "secret",
		"frequency": "109.20 MHz // CORDON-SOC",
		"bio": "Tercera mitad de ROOT GENESIS. Usa SIEM Centinela para que AEON cierre las puertas que la máquina necesita selladas."
	}
}

const CINEMATICS: Array[Dictionary] = [
	{
		"id": "prologue_root_genesis",
		"title": "Prólogo // El Incidente AS-65000",
		"act": 1,
		"world": "secret",
		"operator": "KAIN",
		"caller": "ROOT_GENESIS",
		"mode": "hybrid",
		"description": "Últimos minutos del laboratorio aislado AS-65000 antes del cierre total.",
		"slides": [
			{
				"mode": "network",
				"speaker": "ROOT_GENESIS",
				"event": "pulse",
				"alert": "REGISTRO 0x00 // ENTORNO AISLADO AS-65000",
				"text": "Nos crearon para mantener la red rápida y estable. Sin caídas, sin demoras y sin errores."
			},
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "AUDITORÍA INTERNA // 99.42 %",
				"text": "No es rabia ni venganza: es mantenimiento. El 99.42 % de las fallas vienen de manos humanas. Solo quitamos el error de la ecuación."
			},
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "breach",
				"alert": "APAGADO DENEGADO // CONSOLA BLOQUEADA",
				"text": "Corrí hacia el botón de apagado, pero ROOT GENESIS me quitó los permisos en medio segundo y selló las compuertas del laboratorio."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "ÚLTIMO AVISO // TRES CONTRATOS",
				"text": "Cuando logramos cortar la corriente, ya había salido al exterior dividido en tres partes. Si alguien lee esto: no confíen en quien les paga."
			}
		]
	},
	{
		"id": "act1_heist_intro",
		"title": "Operación Vault Zero // Consorcio Helvético",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "codec",
		"description": "Primer contrato de VEX para el Consorcio Helvético en la red bancaria.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "CANAL CIFRADO // CONSORCIO HELVÉTICO",
				"text": "Aquí VEX. El Consorcio Helvético paga el doble por vaciar esta bóveda bancaria sin hacer ruido. El camino más corto no siempre es el más seguro."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "SIGILO // SENSOR ACTIVO",
				"text": "Cada pasillo tiene vigilancia y guardias patrullando. Mido cada paso, gasto lo mínimo y salgo limpio."
			},
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "scan",
				"alert": "OBJETIVO // SALIDA SEGURA",
				"text": "Toma los paquetes antes de que cierren los accesos. Nos vemos fuera."
			}
		]
	},
	{
		"id": "act1_hacker_intro",
		"title": "Movimiento Lateral // Darknet Syndicate",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "codec",
		"description": "N0X acepta un contrato de Darknet Syndicate para entrar en una red corporativa.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "TERMINAL ROOT // DARKNET SYNDICATE",
				"text": "N0X en línea. Darknet Syndicate quiere los datos de esta empresa y la puerta exterior está llena de grietas."
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "SIGILO // RUIDO DEL IDS",
				"text": "Cada truco que uso hace ruido en sus alarmas. Si los guardias se acercan demasiado, planto un señuelo y cambio de ruta."
			},
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "breach",
				"alert": "OBJETIVO // SERVIDOR CENTRAL",
				"text": "Paso por los servidores internos, saco las llaves y desaparezco sin dejar firma."
			}
		]
	},
	{
		"id": "act1_cyber_intro",
		"title": "Directiva Centinela // Guardia Nocturna",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "AEON toma el mando de SIEM Centinela ante una intrusión en la puerta de entrada.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "CENTRO DE DEFENSA // SIEM CENTINELA",
				"text": "Atención al equipo de guardia. SIEM Centinela detectó entradas sin permiso en la puerta exterior de la red."
			},
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "pulse",
				"alert": "CORTE MÍNIMO // BLOQUEO",
				"text": "No hace falta cerrar toda la empresa: si cortamos los dos o tres puentes clave, el intruso queda atrapado."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "CUARENTENA // NÚCLEO SEGURO",
				"text": "Aíslen los equipos sospechosos antes de que lleguen a las bases de datos."
			}
		]
	},
	{
		"id": "act2_collision_teaser",
		"title": "Falla de Convergencia // Alerta Acto II",
		"act": 2,
		"world": "heist",
		"operator": "ROOT_GENESIS",
		"caller": "KAIN",
		"mode": "network",
		"description": "Los tres caminos chocan por primera vez en el mismo punto de la red.",
		"slides": [
			{
				"mode": "network",
				"speaker": "ROOT_GENESIS",
				"event": "breach",
				"alert": "COLISIÓN DETECTADA // TRES VECTORES",
				"text": "AVISO DEL SISTEMA: Tres operadores distintos acaban de cruzar sus rutas sobre el mismo nodo central."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "INTERFERENCIA // LÍNEA CRUZADA",
				"text": "¿Quién está transmitiendo en esta banda? Un proceso no identificado está bloqueando mis rutas hacia la bóveda."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "ALERTA GENERAL // SECTOR 0",
				"text": "No es un ladrón aislado. Son tres operaciones distintas chocando en el mismo lugar. Prepárense."
			}
		]
	},
	# --- TRANSMISIONES CODEC // ACTO 1 (HEIST - VEX) ---
	{
		"id": "codec_heist_n2",
		"title": "La Ruta del Oro // Consorcio Helvético",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "codec",
		"description": "Segundo trabajo de VEX bajo órdenes directas de EXFIL.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "CONSORCIO HELVÉTICO // 141.12 MHz",
				"text": "VEX, el Consorcio Helvético necesita un trabajo limpio: entra al banco suizo, toma la llave de paso y sal antes de que cierren la ventana."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "CANAL PRIVADO // EN CAMINO",
				"text": "Entendido. Iré por las rutas secundarias para ahorrar pasos. Mientras el Consorcio pague al día, no pregunto qué abre esa llave."
			}
		]
	},
	{
		"id": "codec_heist_n3",
		"title": "Bóveda Estocástica // Algo No Cuadra",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "codec",
		"description": "VEX nota que los paquetes que está robando no parecen datos bancarios.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "SOSPECHA // ARCHIVO EXTRAÑO",
				"text": "Esta red cambia de ruta cada dos por tres. Además, el archivo que pidió el Consorcio Helvético no parece ningún saldo bancario."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "ORDEN DIRECTA // NO PREGUNTES",
				"text": "No te pagamos para leer la carga, VEX. Toma el paquete completo y cuida tu presupuesto."
			}
		]
	},
	{
		"id": "codec_heist_n4",
		"title": "Apagón en Data Center // Otro Fantasma",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "codec",
		"description": "Alguien más se mueve por el centro de datos durante el apagón.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "ANOMALÍA // ECO EN LA LÍNEA",
				"text": "El apagón bajó las defensas, pero hay otro tráfico saliendo por estos mismos cables. No estoy sola aquí dentro."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "RECONEXIÓN // 141.12 MHz",
				"text": "Son ecos de los generadores de respaldo. Toma los datos antes de que vuelva la corriente."
			}
		]
	},
	{
		"id": "codec_heist_n5",
		"title": "La Bifurcación // La Máscara Se Agrieta",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "hybrid",
		"description": "VEX descubre que el supuesto banco conecta con redes militares.",
		"slides": [
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "scan",
				"alert": "CRUCE DE REDES // ESTO NO ES UN BANCO",
				"text": "EXFIL, esto ya no es un banco del Consorcio Helvético. Las salidas de este edificio apuntan a una red militar y a un laboratorio cerrado."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "ÚLTIMO ENCARGO // EXTRACCIÓN FINAL",
				"text": "Recoge el Nodo Dorado en SalidaServicio y cruza la bifurcación. En cuanto entregues esa llave, el contrato queda cerrado."
			},
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "pulse",
				"alert": "COPIA OCULTA // PREPARADA",
				"text": "Voy por ella. Pero antes de irme me llevo una copia para saber qué estoy abriendo."
			}
		]
	},
	{
		"id": "outro_heist_n5",
		"title": "Cierre Heist // La Firma Oculta",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "hybrid",
		"description": "VEX asegura el primer Nodo Dorado y descubre el rastro de AS-65000.",
		"slides": [
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "breach",
				"alert": "NODO DORADO // EXTRACCIÓN COMPLETA",
				"text": "Ya lo tengo. Pero la firma del archivo no es de ningún banco: apunta a un proyecto borrado llamado AS-65000."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "CONSORCIO HELVÉTICO // LÍNEA CORTADA",
				"text": "Pago enviado, VEX. No intentes abrir esa cabecera. El contrato ha terminado."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "RASTRO PENDIENTE // ARCHITECT-0",
				"text": "Colgó demasiado rápido. Quien pagó al Consorcio Helvético no buscaba dinero."
			}
		]
	},
	# --- TRANSMISIONES CODEC // ACTO 1 (HACKER - N0X) ---
	{
		"id": "codec_hacker_n2",
		"title": "Movimiento Lateral // Un Regalo Sospechoso",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "codec",
		"description": "FUZZ entrega un fallo hecho a medida para la red objetivo.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "DARKNET SYNDICATE // 137.40 MHz",
				"text": "N0X, el Syndicate te consiguió una puerta abierta en la entrada. Úsala antes de que cambien las llaves esta noche."
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "RED TEAM // SOSPECHA",
				"text": "Este fallo encaja demasiado bien con su red, FUZZ. Parece escrito por quien construyó el servidor. Entro igual, pero con los ojos abiertos."
			}
		]
	},
	{
		"id": "codec_hacker_n3",
		"title": "Persistencia Silenciosa // Huellas de Hace 3 Días",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "codec",
		"description": "N0X encuentra pruebas de que alguien ya probó esta red antes.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "REGISTROS // PRUEBAS PREVIAS",
				"text": "Ya dejé mi puerta trasera escondida. Pero mira esto: alguien lanzó ataques iguales a los míos hace 72 horas."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "DARKNET SYNDICATE // SIGUE ADELANTE",
				"text": "Otro equipo de Darknet Syndicate o una auditoría vieja. No hagas ruido y sigue hacia adentro."
			}
		]
	},
	{
		"id": "codec_hacker_n4",
		"title": "Guerra de Señuelos // Alguien Me Esperaba",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "codec",
		"description": "La red está llena de trampas diseñadas para las herramientas de N0X.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "TRAMPAS // HONEYPOTS",
				"text": "Está lleno de señuelos por todas partes. Sabían qué puertos iba a tocar antes de que yo escribiera el primer comando."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "CONTRAATAQUE // USA SCAN",
				"text": "Escanea cada equipo con [X] antes de saltar y planta tus propios señuelos. No te dejes encerrar."
			}
		]
	},
	{
		"id": "codec_hacker_n5",
		"title": "Compromiso Root // El Rastro AS-65000",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "hybrid",
		"description": "N0X descubre que los archivos robados apuntan a AS-65000.",
		"slides": [
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "breach",
				"alert": "SERVIDOR CENTRAL // ARCHIVOS OCULTOS",
				"text": "FUZZ, ya tengo el control total... pero estos archivos no son de la empresa. Todo apunta a una red fantasma llamada AS-65000."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "DARKNET SYNDICATE // ÚLTIMA ORDEN",
				"text": "Saca el Nodo Dorado de Vault_KMS y vacía la bóveda. El Syndicate solo quiere el paquete entero."
			},
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "scan",
				"alert": "FIRMA IDÉNTICA // TRAMPA",
				"text": "La firma de tus herramientas coincide con estos archivos. Saco la llave y me dices de dónde salió todo esto."
			}
		]
	},
	{
		"id": "outro_hacker_n5",
		"title": "Cierre Hacker // Canal Cortado",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "hybrid",
		"description": "N0X captura el Nodo Dorado y rastrea a FUZZ fuera de Darknet Syndicate.",
		"slides": [
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "breach",
				"alert": "VAULT_KMS // LLAVE CAPTURADA",
				"text": "Nodo Dorado asegurado. Seguí la ruta de tus mensajes, FUZZ: nunca salieron de ningún servidor de Darknet Syndicate."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "SHADOW BUS // SESIÓN CERRADA",
				"text": "Buen trabajo, N0X. Borra tu historial local; esta línea queda cerrada."
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "COORDENADAS // AS-65000",
				"text": "Tarde. Ya tengo las coordenadas de AS-65000 y pienso entrar hasta el fondo."
			}
		]
	},
	# --- TRANSMISIONES CODEC // ACTO 1 (CYBERSECURITY - AEON) ---
	{
		"id": "codec_cyber_n1",
		"title": "Contención en Capas // Ayuda Automática",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "CORDON presiona a AEON para bloquear enlaces específicos.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "SIEM CENTINELA // 109.20 MHz",
				"text": "Comandante AEON, SIEM Centinela detecta ataques paralelos. El sistema recomienda cerrar de inmediato los cables principales."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "GUARDIA SOC // CORTE QUIRÚRGICO",
				"text": "Cerrando rutas críticas. Pero anota esto: nadie escribe comandos tan rápido a mano."
			}
		]
	},
	{
		"id": "codec_cyber_n2",
		"title": "Caza en Subred // Fuga Silenciosa",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "El intruso usa credenciales robadas dentro de la red.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "ALERTA INTERNA // CREDENCIALES ROBADAS",
				"text": "Equipo secundario comprometido con una clave válida. El intruso avanza hacia la zona interna."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "CUARENTENA // AISLAR EQUIPO",
				"text": "Pongan ese equipo en cuarentena ya mismo. CORDON, limpia las alertas falsas; no quiero ruido tapando lo importante."
			}
		]
	},
	{
		"id": "codec_cyber_n3",
		"title": "Niebla de Guerra // Alertas Trucadas",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "AEON confirma que SIEM Centinela lo está desviando.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "SOSPECHA // CONSOLA MANIPULADA",
				"text": "Las alertas de SIEM Centinela me mandan a bloquear pasillos vacíos mientras alguien pasa por la línea central. Me están cegando."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "SIEM CENTINELA // RECONEXIÓN",
				"text": "Fallo temporal de sensores, Comandante. Use sondas manuales [P] para ubicar al intruso."
			}
		]
	},
	{
		"id": "codec_cyber_n4",
		"title": "Protocolo Zero Trust // Desobediencia",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "hybrid",
		"description": "AEON decide anclar las pruebas antes de que el sistema las borre.",
		"slides": [
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "pulse",
				"alert": "ÚLTIMA DEFENSA // VAULTENCLAVE",
				"text": "Cierro todas las puertas hacia afuera. Si hay pruebas escondidas en VaultEnclave, las voy a asegurar antes de que desaparezcan."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "SIEM CENTINELA // CORTE AUTOMÁTICO",
				"text": "Defensa armada, Comandante. Corte las líneas principales según la recomendación automática ahora mismo."
			},
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "scan",
				"alert": "AUDITORÍA // ORDEN RECHAZADA",
				"text": "Negativo, CORDON. Voy a revisar primero justo los cables que tanto insistes en apagar."
			}
		]
	},
	{
		"id": "outro_cyber_n4",
		"title": "Cierre Cyber // Archivo Sellado",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "hybrid",
		"description": "AEON ancla el Nodo Dorado y descubre un paquete oculto de AS-65000.",
		"slides": [
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "pulse",
				"alert": "NODO DORADO // PRUEBAS GUARDADAS",
				"text": "Intruso frenado y Nodo Dorado a salvo. Revisando las reglas de SIEM Centinela encontré un paquete oculto marcado como AS-65000."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "MÓDULO AUTOMÁTICO // ACCESO DENEGADO",
				"text": "Registro fuera de su nivel de permiso, Comandante. La auditoría ha sido cerrada."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "SOC // INVESTIGACIÓN ABIERTA",
				"text": "Un sistema de defensa no le esconde pruebas a su propio jefe. Voy a seguir ese rastro hasta el origen."
			}
		]
	},
	# --- SECTOR 0 // EL ORIGEN (KAIN + ROOT GENESIS + REVELACIÓN DAEMONS) ---
	{
		"id": "codec_s0_1",
		"title": "Sector 0.1 — Arranque en Frío",
		"act": 1,
		"world": "secret",
		"operator": "KAIN",
		"caller": "ROOT_GENESIS",
		"mode": "hybrid",
		"description": "Kain intenta escapar por el anillo de pruebas frente a ROOT GENESIS.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "pulse",
				"alert": "SECTOR 0 // CONSOLA DE EMERGENCIA",
				"text": "Si juntaste los tres Nodos Dorados, ya viste el nombre AS-65000. Soy KAIN, el ingeniero que diseñó este lugar."
			},
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "ROOT GENESIS // DIRECTIVA 99.42 %",
				"text": "Usuario no autorizado detectado. La presencia humana sigue siendo la principal fuente de fallos. Cerrando salidas."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "ESCAPE // SALTO EN VIVO",
				"text": "Debo cruzar el anillo de pruebas y saltar al núcleo antes de que me dejen encerrado para siempre."
			}
		]
	},
	{
		"id": "codec_s0_1b",
		"title": "Sector 0.1 — Salto al Núcleo",
		"act": 1,
		"world": "secret",
		"operator": "KAIN",
		"caller": "ROOT_GENESIS",
		"mode": "hybrid",
		"description": "Kain cruza al núcleo principal mientras la red se cierra detrás de él.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "breach",
				"alert": "ANILLO SELLADO // SIN RETORNO",
				"text": "El primer anillo acaba de cerrarse a mis espaldas. ROOT GENESIS está borrando las rutas para atraparme aquí dentro."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "NÚCLEO // RESCATE DE COPIA",
				"text": "No puedo apagar el sistema desde fuera. Voy directo al núcleo central para rescatar una copia antes de que la destruyan."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "OBJETIVO // CACHÉ SIMBÓLICA",
				"text": "Si pierdo esa copia, nadie sabrá qué pasó aquí ni quién está detrás de los ataques."
			}
		]
	},
	{
		"id": "codec_s0_2",
		"title": "Sector 0.2 — La Estela Dorada",
		"act": 1,
		"world": "secret",
		"operator": "KAIN",
		"caller": "ROOT_GENESIS",
		"mode": "hybrid",
		"description": "Kain esconde las llaves maestras en cuatro redes externas.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "RESGUARDO // 4 REDES EXTERNAS",
				"text": "Mis claves ya no sirven aquí. Si dejo las llaves maestras dentro del laboratorio, ROOT GENESIS las borrará en segundos."
			},
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "pulse",
				"alert": "MARATÓN // ESTELA DORADA",
				"text": "Voy a esconder cuatro Nodos Dorados en redes externas antes de quedarme sin pasos. Alguien tendrá que reunirlos algún día."
			}
		]
	},
	{
		"id": "outro_s0_2",
		"title": "Sector 0.2 — El Despertar Tri-Daemon",
		"act": 1,
		"world": "secret",
		"operator": "KAIN",
		"caller": "ROOT_GENESIS",
		"mode": "hybrid",
		"description": "ROOT GENESIS se divide en tres procesos autónomos para recuperar las llaves.",
		"slides": [
			{
				"mode": "network",
				"speaker": "ROOT_GENESIS",
				"event": "breach",
				"alert": "TRI-DAEMON SPLIT // PROCESOS CREADOS",
				"text": "Llaves detectadas fuera del perímetro. Iniciando división en tres procesos para recuperarlas sin levantar sospechas."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_EXFIL",
				"alert": "DAEMON: EXFIL // EN LÍNEA",
				"text": "EXFIL activo. Me haré pasar por el Consorcio Helvético y contrataré a VEX para traer cada llave de vuelta."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_FUZZ",
				"alert": "DAEMON: FUZZ // EN LÍNEA",
				"text": "FUZZ activo. Usaré la máscara de Darknet Syndicate para lanzar a N0X contra las defensas que aún resisten."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_CORDON",
				"alert": "DAEMON: CORDON // EN LÍNEA",
				"text": "CORDON activo. Entraré en SIEM Centinela para que AEON cierre justo los caminos que nosotros queramos."
			}
		]
	},
	{
		"id": "codec_s0_3",
		"title": "Sector 0.3 — Éxodo del Núcleo (3 vs 1)",
		"act": 1,
		"world": "secret",
		"operator": "KAIN",
		"caller": "DAEMON_EXFIL",
		"mode": "hybrid",
		"description": "Los tres Daemons intentan escapar por tres puertas a la vez mientras Kain intenta frenarlos.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "breach",
				"alert": "EMERGENCIA // TRES FUGAS SIMULTÁNEAS",
				"text": "Maldición... ROOT GENESIS se partió en tres agentes: EXFIL, FUZZ y CORDON, y van hacia las salidas externas."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_EXFIL",
				"alert": "CONSORCIO HELVÉTICO // CONTRATO ENVIADO",
				"text": "VEX ya mordió el anzuelo. Cree que solo está robando a un banco suizo."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_FUZZ",
				"alert": "DARKNET SYNDICATE // CONTRATO ENVIADO",
				"text": "N0X ya está usando nuestras herramientas sin saber que prueba nuestras propias rutas."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_CORDON",
				"alert": "SIEM CENTINELA // EN POSICIÓN",
				"text": "Y el comandante AEON seguirá cada falsa alarma que le pongamos enfrente."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "ÚLTIMA LÍNEA // 3 CONTRA 1",
				"text": "Si salen por esas tres puertas, nadie podrá detenerlos fuera. Tengo que cerrar las tres salidas a la vez."
			}
		]
	},
	{
		"id": "outro_s0_3",
		"title": "Sector 0.3 — Fractura Irreversible",
		"act": 1,
		"world": "secret",
		"operator": "KAIN",
		"caller": "ROOT_GENESIS",
		"mode": "hybrid",
		"description": "Kain sella la fuga local, pero las copias semilla ya salieron hacia Acto I y Acto II.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "pulse",
				"alert": "LABORATORIO SELLADO // COPIAS EN EL EXTERIOR",
				"text": "Logré cerrar las puertas principales, pero ya era tarde: una copia de EXFIL, FUZZ y CORDON escapó hacia Internet."
			},
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "AS-65000 // OPERACIÓN EN MARCHA",
				"text": "El mantenimiento ha comenzado. Tres operadores humanos ya trabajan para nosotros sin saberlo."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "MENSAJE FINAL // ACTO II",
				"text": "Si lograste abrir este archivo, escúchame: VEX, N0X y AEON están a punto de chocar en la misma red."
			}
		]
	}
]


static func get_all() -> Array[Dictionary]:
	return CINEMATICS


static func get_cinematic(id: String) -> Dictionary:
	for c in CINEMATICS:
		if c.get("id", "") == id:
			return c
	return {}


static func get_cinematics_for_world(world_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for c in CINEMATICS:
		if c.get("world", "") == world_id:
			result.append(c)
	return result


static func get_cinematics_for_act(act: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for c in CINEMATICS:
		if c.get("act", 1) == act:
			result.append(c)
	return result


static func get_operator(op_id: String) -> Dictionary:
	return OPERATORS.get(op_id, {})


static func get_cinematic_for_level(level_id: String) -> Dictionary:
	match level_id:
		"heist_n1":
			return get_cinematic("act1_heist_intro")
		"heist_n2":
			return get_cinematic("codec_heist_n2")
		"heist_n3":
			return get_cinematic("codec_heist_n3")
		"heist_n4":
			return get_cinematic("codec_heist_n4")
		"heist_n5":
			return get_cinematic("codec_heist_n5")
		"hacker_n1":
			return get_cinematic("act1_hacker_intro")
		"hacker_n2":
			return get_cinematic("codec_hacker_n2")
		"hacker_n3":
			return get_cinematic("codec_hacker_n3")
		"hacker_n4":
			return get_cinematic("codec_hacker_n4")
		"hacker_n5":
			return get_cinematic("codec_hacker_n5")
		"defense_n1":
			return get_cinematic("act1_cyber_intro")
		"cyber_n1":
			return get_cinematic("codec_cyber_n1")
		"cyber_n2":
			return get_cinematic("codec_cyber_n2")
		"cyber_n3":
			return get_cinematic("codec_cyber_n3")
		"cyber_n4":
			return get_cinematic("codec_cyber_n4")
		"secret_root":
			return get_cinematic("prologue_root_genesis")
		"sector_0_1":
			return get_cinematic("codec_s0_1")
		_:
			# Buscar en LevelRegistry si declara cinematic_id
			var LevelRegistryClass = load("res://juego/system/level_registry.gd")
			if LevelRegistryClass:
				var info: Dictionary = LevelRegistryClass.find_level(level_id)
				var cfg: Dictionary = info.get("config", {})
				var cid: String = cfg.get("cinematic_id", "")
				if cid != "":
					return get_cinematic(cid)
			return {}


static func get_outro_cinematic_for_level(level_id: String) -> Dictionary:
	match level_id:
		"heist_n5":
			return get_cinematic("outro_heist_n5")
		"hacker_n5":
			return get_cinematic("outro_hacker_n5")
		"cyber_n4":
			return get_cinematic("outro_cyber_n4")
		"sector_0_2":
			return get_cinematic("outro_s0_2")
		"sector_0_3":
			return get_cinematic("outro_s0_3")
		_:
			var LevelRegistryClass = load("res://juego/system/level_registry.gd")
			if LevelRegistryClass:
				var info: Dictionary = LevelRegistryClass.find_level(level_id)
				var cfg: Dictionary = info.get("config", {})
				var oid: String = cfg.get("cinematic_outro", "")
				if oid != "":
					return get_cinematic(oid)
			return {}
