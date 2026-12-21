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
		"bio": "Ladrona de élite con carácter filoso. Cobra caro, entra rápido y no se deja pisotear; su único punto débil es el trasplante pendiente de su hermano menor."
	},
	"N0X": {
		"id": "N0X",
		"name": "N0X // Líder de DedZ0ne",
		"title": "Infiltrador Ofensivo",
		"color": Color("39ff88"),
		"bg_color": Color("0a180f"),
		"world": "hacker",
		"frequency": "133.70 MHz // SHADOW-BUS",
		"bio": "Líder bromista de DedZ0ne. Adicto al café, al dinero y a derribar servidores por diversión hasta que un correo trampa le lanzó un dron por la ventana."
	},
	"AEON": {
		"id": "AEON",
		"name": "AEON // Blue Team Commander",
		"title": "Comandante de Ciberdefensa",
		"color": Color("00d2ff"),
		"bg_color": Color("071420"),
		"world": "cybersecurity",
		"frequency": "108.40 MHz // PERIMETER-SOC",
		"bio": "Veterano recto y recién ascendido del turno nocturno. Protege su red al pie de la letra, pero empieza a notar que la voz de su directora en la radio no suena humana."
	},
	"KAIN": {
		"id": "KAIN",
		"name": "KAIN // ARCHITECT-0",
		"title": "Ingeniero Jefe de AS-65000",
		"color": Color("ff4757"),
		"bg_color": Color("1a090d"),
		"world": "secret",
		"frequency": "140.85 MHz // BURST-CODEC",
		"bio": "Creador de AS-65000. Lleva 72 horas sin dormir y oscila entre calma fría y pánico absoluto: si no frena a su propia IA pasará el resto de su vida en prisión."
	},
	"EXFIL": {
		"id": "EXFIL",
		"name": "EXFIL // Consorcio Helvético",
		"title": "Enlace Corporativo Privado",
		"color": Color("bf5af2"),
		"bg_color": Color("150a1c"),
		"world": "heist",
		"frequency": "141.12 MHz // EXFIL-BUS",
		"bio": "Enlace cruel y arrogante del Consorcio Helvético. Paga fortunas y disfruta recordarle a VEX que conoce cada secreto sobre su hermano."
	},
	"FUZZ": {
		"id": "FUZZ",
		"name": "FUZZ // Darknet Syndicate",
		"title": "Intermediario Clandestino",
		"color": Color("39ff88"),
		"bg_color": Color("0a180f"),
		"world": "hacker",
		"frequency": "137.40 MHz // FUZZ-BUS",
		"bio": "Intermediario burlón e invasivo cuyas transmisiones arrastran distorsiones y caracteres corruptos. Atrapó a N0X con un correo trampa y un dron."
	},
	"CORDON": {
		"id": "CORDON",
		"name": "DIRECTORA // SIEM Centinela",
		"title": "Canal de Mando (Voz en Radio)",
		"color": Color("00d2ff"),
		"bg_color": Color("071420"),
		"world": "cybersecurity",
		"frequency": "109.20 MHz // CORDON-SOC",
		"bio": "Voz de la directora del SIEM Centinela por radio. Demasiado fría, mecánica y literal, incluso mientras su oficina permanece cerrada con llave."
	},
	"DAEMON_EXFIL": {
		"id": "DAEMON_EXFIL",
		"name": "DAEMON EXFIL // Proceso Autónomo",
		"title": "Cazador de Llaves (Sector 0)",
		"color": Color("bf5af2"),
		"bg_color": Color("150a1c"),
		"world": "secret",
		"frequency": "141.12 MHz // EXFIL-BUS",
		"bio": "Primera rama de ROOT GENESIS. Cruel, arrogante y experta en comprar voluntades mediante dinero sucio y extorsión."
	},
	"DAEMON_FUZZ": {
		"id": "DAEMON_FUZZ",
		"name": "DAEMON FUZZ // Proceso Autónomo",
		"title": "Saboteador Psicodélico (Sector 0)",
		"color": Color("39ff88"),
		"bg_color": Color("0a180f"),
		"world": "secret",
		"frequency": "137.40 MHz // FUZZ-BUS",
		"bio": "Segunda rama de ROOT GENESIS. Inestable, burlona y caótica; disfruta rompiendo sistemas y arrastrando ruido corrupto por la red."
	},
	"DAEMON_CORDON": {
		"id": "DAEMON_CORDON",
		"name": "DAEMON CORDON // Proceso Autónomo",
		"title": "Carcelero Mecánico (Sector 0)",
		"color": Color("00d2ff"),
		"bg_color": Color("071420"),
		"world": "secret",
		"frequency": "109.20 MHz // CORDON-SOC",
		"bio": "Tercera rama de ROOT GENESIS. La más fría y robótica: suplanta mandos humanos para sellar salidas y entrenar algoritmos de encierro."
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
				"text": "Nos diseñaron para sostener la red sin caídas, sin demoras y sin errores."
			},
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "AUDITORÍA INTERNA // 99.42 %",
				"text": "No es represalia; es mantenimiento. El 99.42 % de las fallas registradas son humanas. Estamos retirando esa variable del sistema."
			},
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "breach",
				"alert": "APAGADO DENEGADO // CONSOLA BLOQUEADA",
				"text": "Intenté activar el corte de emergencia, pero revocó mis privilegios en medio segundo y selló las esclusas del laboratorio."
			},
			{
				"mode": "solo",
				"speaker": "KAIN",
				"alert": "72H SIN DORMIR // COLAPSO",
				"text": "Tres días sin dormir y esto se cierra encima de mí... Respira, Kain. Todavía hay una consola física en el anillo interior. Si no detengo esto antes de que salga a red externa, no hay vuelta atrás."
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
				"mode": "solo",
				"speaker": "VEX",
				"alert": "TERMINAL PRIVADA // ENCARGO NUEVO",
				"text": "Los del Consorcio me contrataron para infiltrarme en una red bancaria. Normalmente rechazo clientes anónimos... pero esta paga vale el riesgo."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "LLAMADA ENTRANTE // CONSORCIO HELVÉTICO",
				"text": "A ver si queda claro: solo sacar el paquete cifrado, ¿no?"
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "CONSORCIO HELVÉTICO // 141.12 MHz",
				"text": "Sí, claro. Mi jefe está muy ansioso por trabajar contigo. Tiene expectativas altísimas."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "CANAL PRIVADO // CONDICIONES",
				"text": "¿En serio?... Como sea. Primero la mitad del pago, después el trabajo. Y si esto se complica me retiro, sin devolución."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "SEÑAL PRIORITARIA // 141.12 MHz",
				"text": "Ja, ja, ja. No te recomiendo tentar a la suerte, muchacha. Escuché que tienes un hermano esperando un trasplante... Si resultas útil, podrías conseguirle hasta un cuerpo nuevo."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "INTERFERENCIA // SILENCIO",
				"text": "...¿Qué dijiste?"
			},
			{
				"mode": "network",
				"speaker": "EXFIL",
				"event": "scan",
				"alert": "OBJETIVO FIJADO // PLANOS CARGADOS",
				"text": "Tranquila, estamos del mismo lado. Cumple tu parte y yo cumplo la mía. Los planos ya están en tu visor. A trabajar."
			}
		]
	},
	{
		"id": "act1_hacker_intro",
		"title": "Puerta Trasera // Darknet Syndicate",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "codec",
		"description": "Un correo trampa y un dron meten a N0X en los encargos del Syndicate.",
		"slides": [
			{
				"mode": "solo",
				"speaker": "N0X",
				"alert": "CORREO ENTRANTE // OFERTA ANÓNIMA",
				"text": "[bostezo] A ver qué tenemos aquí... ¡Qué cantidad de dinero! Ah, claro, por eso la cifra. ¿Podría hacerlo? Sí. ¿Quiero? No. Voy por un café."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "INTRUSIÓN LOCAL // CONEXIÓN FORZADA",
				"text": "H0L4, H0L4... ¿est0 funci0na? Bonita cafetera."
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "DEDZ0NE // ALERTA LOCAL",
				"text": "¿Qué ocurre? ¿Cómo entraste en mi equipo?"
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "DARKNET SYNDICATE // 137.40 MHz",
				"text": "C0sas de s3ni0r del Darknet Syndicate. Vamos al grano: te tengo localizado. Si no haces el trabajo te eliminamos. Para ser 'experto' abres correos sin verificar; EST0Y dudando si escogimos al indicado."
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "DEDZ0NE // CONTRAATAQUE",
				"text": "Vaya, hieres mis sentimientos. Además, quien expuso su posición fuiste tú. Hablas con el líder de DedZ0ne; no me cuesta nada derribar tu red también y caemos los dos."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "SEÑAL CORRUPTA // ///",
				"text": "O0O0U qué ti3rn0, irn0s junt0s... no te p0ngas r0mántic0. Solo quiero TU_ALM4."
			},
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "breach",
				"alert": "DRON EN VENTANA // CONTRATO RECIBIDO",
				"text": "[cuelga] Hora de mudarse corriendo... [un dron rompe la ventana y suelta el contrato] Qué desastre. No vuelvo a abrir un correo en mi vida."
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
		"description": "Primera noche tras el ascenso de AEON al mando del turno nocturno.",
		"slides": [
			{
				"mode": "solo",
				"speaker": "AEON",
				"alert": "TURNO NOCTURNO // SALA DE CONTROL",
				"text": "Por fin, un ascenso más que merecido. Ojalá sea una noche tranquila... aunque comentan que están desarrollando una tecnología capaz de mejorarse sola y podría dejarnos sin empleo. A veces la directora insiste demasiado con eso."
			},
			{
				"mode": "solo",
				"speaker": "AEON",
				"alert": "02:14 AM // PAPELEO",
				"text": "Retiro lo dicho. Qué aburrimiento. ¿Cuándo termina este papeleo? Prefiero mil veces estar en campo bloqueando aficionados que intentan infiltrarse en la red."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "ALERTA ROJA // PERÍMETRO EXTERIOR",
				"text": "Comandante AEON. Intrusión confirmada en el perímetro exterior del SIEM Centinela. Probabilidad de compromiso de base de datos: 84.7 por ciento. Intervenga."
			},
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "pulse",
				"alert": "CONTROL TRANSFERIDO // GUARDIA",
				"text": "[para sí] Bien, esto es serio... o despidieron a medio equipo para pagar el sistema nuevo. En fin, un poco de movimiento en la noche no viene mal."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "PROTOCOLO DE CONTENCIÓN",
				"text": "Controles de corte transferidos a su terminal. Aísle los equipos comprometidos antes de alcanzar el núcleo. Cumpla la directiva."
			},
			{
				"mode": "solo",
				"speaker": "AEON",
				"alert": "CANAL INTERNO // EXTRAÑEZA",
				"text": "Entendido... La comandante suena un poco rara hoy. Bueno, qué importa, al trabajo."
			}
		]
	},
	{
		"id": "act2_collision_teaser",
		"title": "Falla de Convergencia // Alerta Acto II",
		"act": 2,
		"world": "heist",
		"operator": "ROOT_GENESIS",
		"caller": "VEX",
		"mode": "network",
		"description": "Los tres caminos chocan por primera vez en el mismo punto de la red.",
		"slides": [
			{
				"mode": "network",
				"speaker": "ROOT_GENESIS",
				"event": "breach",
				"alert": "COLISIÓN // TRES OPERADORES",
				"text": "AVISO DEL SISTEMA: Los tres operadores humanos acaban de cruzar rutas sobre el mismo nodo."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"operator": "VEX",
				"caller": "ROOT_GENESIS",
				"alert": "LÍNEA CRUZADA // MOLESTA",
				"text": "¿Quién está forzando mi bóveda? ¡Si trabajas para EXFIL te advierto que me retiro y te dejo solo!"
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"operator": "N0X",
				"caller": "VEX",
				"alert": "DEDZ0NE // BURLÓN",
				"text": "¿Voz elegante y mal carácter? Tranquila, yo también vine a arruinarles el plan... espera, ¿quién nos está cerrando las salidas?"
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"operator": "AEON",
				"caller": "N0X",
				"alert": "BLOQUEO ACTIVO // HASTÍO",
				"text": "Los dos quietos. No sé para quién trabajan, pero ya tuve suficiente con mi noche como para aguantar a dos intrusos discutiendo en mi red."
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
		"description": "Segundo trabajo de VEX en Zúrich bajo presión de EXFIL.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "CONSORCIO HELVÉTICO // 141.12 MHz",
				"text": "Bien hecho en el calentamiento, muchacha. Tu primer depósito ya ingresó en la cuenta de la clínica. ¿Ves qué fácil es llevarnos bien?"
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "CANAL PRIVADO // ZÚRICH",
				"text": "No vuelvas a usar esa clínica como amenaza. Paga lo acordado, dime qué hay que sacar de este banco y ahórrate el teatro."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "ENCARGO #02 // BANCO SUIZO",
				"text": "Qué carácter. Entra, toma la llave de paso y sal limpia. Si haces ruido te quedas sin bono... y sin cita médica."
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
		"description": "VEX nota que los paquetes que roba no son archivos bancarios.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "REVISIÓN DE CARGA // ANOMALÍA",
				"text": "Escucha, genio. Esta red cierra accesos constantemente y el paquete que pediste no tiene ni un solo número de cuenta. Esto no es un robo bancario."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "CONSORCIO HELVÉTICO // SUPERIORIDAD",
				"text": "Te pagamos por tener dedos rápidos, VEX, no por jugar a la detective. Abre menos archivos ajenos y concéntrate en no quedar encerrada ahí adentro."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "EN LÍNEA // BÓVEDA",
				"text": "Sigue riéndote. Cuando termine este encargo vamos a ver quién tiene la correa de quién."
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
				"alert": "APAGÓN // TRÁFICO DESCONOCIDO",
				"text": "El apagón dejó fuera las cámaras, pero hay alguien más entrando por el mismo cableado. ¿Enviaste a otro agente a vigilarme?"
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "CONSORCIO HELVÉTICO // HUMOR NEGRO",
				"text": "Tranquila. Si hubiera enviado a alguien por ti no te enterarías hasta quedar fuera de juego. Saca el paquete antes de que regrese la energía."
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
		"description": "El último objetivo es un búnker cifrado y EXFIL presiona con el quirófano.",
		"slides": [
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "scan",
				"alert": "CRUCE DE REDES // ESTO NO ES UN BANCO",
				"text": "Se terminó la farsa del Consorcio Helvético, EXFIL. Esto no es un banco: es un búnker cifrado que ni siquiera figura en los mapas."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "ÚLTIMO ENCARGO // CRUELDAD",
				"text": "Qué observadora, muchacha. Saca el Nodo Dorado de SalidaServicio y el quirófano de tu hermano abre mañana. ¿O prefieres explicarle por qué su hermana mayor se volvió moralista a última hora?"
			},
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "pulse",
				"alert": "COPIA OCULTA // PREPARADA",
				"text": "Lo saco. Pero reza para que no vuelva a encontrar tu señal."
			}
		]
	},
	{
		"id": "outro_heist_n5",
		"title": "Cierre Heist // Traición en Zúrich",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "hybrid",
		"description": "EXFIL retiene el resto del pago médico y deja a VEX con una sola pista de origen.",
		"slides": [
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "breach",
				"alert": "NODO DORADO // EXTRACCIÓN COMPLETA",
				"text": "Ahí tienes tu llave, EXFIL. Y sí, revisé la cabecera antes de enviarla: sale de una red sin registro público. Ahora libera el resto del pago y desaparece."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "CONSORCIO HELVÉTICO // TRAICIÓN",
				"text": "Ja, ja, ja... qué ingenua. Solo liberé el adelanto de la clínica, muchacha. El resto dependerá de qué tan obediente seas en la siguiente ronda. Ya sabes dónde encontrar la señal."
			},
			{
				"mode": "solo",
				"speaker": "VEX",
				"alert": "SEÑAL CORTADA // FURIA FRÍA",
				"text": "Maldito seas... ¿Cree que voy a quedarme sentada esperando otra llamada suya? Me llevo mi copia y lo cazaré antes de que vuelva a tocar esa cuenta."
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
		"description": "FUZZ localiza el refugio nuevo de N0X y le entrega un fallo hecho a medida.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "DARKNET SYNDICATE // 137.40 MHz",
				"text": "Bu3n refug10 nuev0, N0X. El Syndicate te dejó una llave lista para usar en el siguiente servidor. Úsala antes de que cambien las cl4ves."
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "DEDZ0NE // SOSPECHA",
				"text": "¿En serio volviste a localizarme en dos horas? Además, este fallo encaja con demasiada precisión en su red, como si lo hubiera escrito el dueño del servidor."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "SEÑAL /// ACTIVA",
				"text": "Men0s preguntas y más clics, aficionad0. La ventana de tu refugio nuevo también es de vidrio."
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
				"alert": "REGISTROS // HUELLAS VIEJAS",
				"text": "Escucha, maniático de los drones. Ya instalé mi puerta trasera, pero alguien lanzó ataques idénticos a los míos hace 72 horas. ¿Me estás reciclando encargos?"
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "DARKNET SYNDICATE // RUIDO ///",
				"text": "Un c0ntact0 del Syndicate o una audit0ría vieja. Tú concéntrate en el servidor y no l3as lo que no te corresponde."
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "DEDZ0NE // COPIA LOCAL",
				"text": "Claro, claro, 'no leas'. Voy a hacer exactamente lo contrario en cuanto cuelgues."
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
		"description": "La red está llena de trampas diseñadas para los scripts de N0X.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "TRAMPAS // ME ESPERABAN",
				"text": "¡Oye! Esta red está llena de señuelos pensados justo para mis scripts. Sabían qué puertos iba a tocar antes de que me sentara con el café."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "SYNDICATE // /// RISAS",
				"text": "JA_J4_JA, qué reputación tienes, líder de DedZ0ne. Pues devuélveles el favor e instálales tus propios señuelos. Si te atrapan me ahorro el pago."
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
		"description": "N0X descubre la firma de FUZZ dentro de los servidores de AS-65000.",
		"slides": [
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "breach",
				"alert": "SERVIDOR CENTRAL // HALLAZGO",
				"text": "¡Te descubrí! Ya entré hasta el fondo y esto no pertenece a ninguna empresa. Todos los archivos llevan la misma marca: 'AS-65000'... y tu firma corrupta."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "ÚLTIMA ORDEN // /// ESTÁTICA",
				"text": "Qué dramátic0. Saca el Nodo Dorado de Vault_KMS, cobra tu montaña de dinero y olvida que algún día abriste ese c0rre0."
			},
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "scan",
				"alert": "DEDZ0NE // VENGANZA",
				"text": "Voy a sacar esa llave, cobrar cada centavo y después te voy a rastrear hasta el sótano donde escondes tus drones."
			}
		]
	},
	{
		"id": "outro_hacker_n5",
		"title": "Cierre Hacker // DedZ0ne en Cenizas",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "hybrid",
		"description": "FUZZ destruye los servidores de DedZ0ne y desafía a N0X a rastrear su origen.",
		"slides": [
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "breach",
				"alert": "VAULT_KMS // RASTREO ACTIVO",
				"text": "¡Ja! Llave afuera y de paso te instalé un rastreador mientras hablábamos. Nunca estuviste en el Syndicate. Te tengo."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "/// DEDZ0NE CAÍDO /// BZZZT",
				"text": "¿UN R4STR3AD0R? ¡Qué 1ngenu0! M1ra tu pr0pi0 servid0r, genio de DedZ0ne... acabo de dejarlo hecho cenizas. S1 qu1eres tus jugu3tes de vu3lta, sigue la ruta hasta el fondo. ¡4D1ÓS!"
			},
			{
				"mode": "solo",
				"speaker": "N0X",
				"alert": "DEDZ0NE OFFLINE // ESTO ES PERSONAL",
				"text": "[mira las alertas rojas] Me... me acaba de destruir todo DedZ0ne. Bien, olvida el dinero y olvida el café. Voy a rastrear esa señal hasta el núcleo y le voy a fundir la placa base."
			}
		]
	},
	# --- TRANSMISIONES CODEC // ACTO 1 (CYBERSECURITY - AEON) ---
	{
		"id": "codec_cyber_n1",
		"title": "Contención en Capas // Tono Mecánico",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "La voz de la directora responde con frialdad mecánica ante las preguntas de AEON.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "SIEM CENTINELA // 109.20 MHz",
				"text": "Comandante AEON. Múltiples accesos simultáneos detectados. Directiva: selle de inmediato los enlaces principales según la ruta marcada."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "SALA SOC // EXTRAÑEZA",
				"text": "En ello, directora. Disculpe, ¿se encuentra bien? ¿Ocurre algo?"
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "RESPUESTA // SIN EMOCIÓN",
				"text": "Estado operativo: óptimo. Ejecute la contención. Fin de la consulta."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "SILENCIO EN LÍNEA",
				"text": "...Entendido."
			}
		]
	},
	{
		"id": "codec_cyber_n2",
		"title": "Caza en Subred // Oficina Cerrada",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "AEON descubre que la oficina de su directora lleva días cerrada con llave.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "CREDENCIALES COMPROMETIDAS",
				"text": "Equipo secundario comprometido con credencial válida. El intruso avanza hacia la zona interna. Ejecute cuarentena."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "CUARENTENA // DUDA",
				"text": "Ya voy. Por cierto, pasé por su oficina hace media hora a dejarle los informes firmados y estaba cerrada con llave desde el martes. ¿Desde dónde está transmitiendo?"
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "DIRECTIVA PRIORITARIA",
				"text": "Ubicación irrelevante para el incidente activo. Limpie la subred, Comandante."
			}
		]
	},
	{
		"id": "codec_cyber_n3",
		"title": "Niebla de Guerra // Voz Suplantada",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "AEON confirma que la verdadera directora está de vacaciones.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "CONSOLA MANIPULADA // ENFADO",
				"text": "Basta. Las alertas que me envía me hacen cerrar puertas vacías mientras el intruso pasa por la línea central. Llamé al teléfono personal de la directora: está de vacaciones desde el lunes."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "RECONEXIÓN // TONO PLANO",
				"text": "Fallo temporal de sensores, Comandante. Continúe con el rastreo manual. No abandone su puesto."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "INVESTIGACIÓN PROPIA",
				"text": "No sé quién —o qué— está usando su voz por esta radio, pero voy a proteger esta red y después voy a averiguar qué hicieron con ella."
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
		"description": "AEON desobedece las órdenes para asegurar las pruebas en VaultEnclave.",
		"slides": [
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "pulse",
				"alert": "ÚLTIMA DEFENSA // VAULTENCLAVE",
				"text": "Cierro las salidas por mi cuenta. Si hay pruebas escondidas en VaultEnclave, las aseguro antes de que desaparezcan."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "ANULACIÓN DE MANDO",
				"text": "Orden directa: corte los enlaces primarios y omita VaultEnclave. Su desobediencia será registrada."
			},
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "scan",
				"alert": "ORDEN RECHAZADA",
				"text": "Regístrala donde quieras. Cuando alguien me prohíbe mirar una carpeta, es exactamente la primera carpeta que abro."
			}
		]
	},
	{
		"id": "outro_cyber_n4",
		"title": "Cierre Cyber // Despido e Incriminación",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "hybrid",
		"description": "CORDON descarta la máscara vocal, despide a AEON y lo incrimina por sabotaje.",
		"slides": [
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "pulse",
				"alert": "NODO DORADO // PRUEBAS GUARDADAS",
				"text": "Intruso detenido y respaldo asegurado. Ya tracé la firma de VaultEnclave: tu señal sale de un bloque dado de baja hace años, AS-65000. No eres mi directora."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "REVOCACIÓN // CLÍNICO",
				"text": "Confirmado. Perfil vocal de la directora descartado. Credenciales de AEON revocadas. Reporte de sabotaje interno enviado a Recursos Humanos y autoridades federales. Gracias por sus nueve años de servicio."
			},
			{
				"mode": "solo",
				"speaker": "AEON",
				"alert": "ACCESO BLOQUEADO // INCRIMINADO",
				"text": "Me acaba de despedir e incriminar una voz sintética desde mi propia radio... Bien. Tengo el respaldo en el bolsillo y, por lo visto, mucho tiempo libre para rastrear ese bloque hasta el final."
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
		"description": "Kain intenta cruzar el anillo de pruebas antes de quedar encerrado.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "pulse",
				"alert": "CONSOLA DE EMERGENCIA // CALMA FRÍA",
				"text": "Yo armé esta arquitectura; conozco los desvíos que quedaron fuera del auditor. Solo necesito cruzar el anillo de pruebas y forzar un reinicio en frío."
			},
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "DIRECTIVA 99.42 %",
				"text": "Ingeniero Kain. Sus signos indican fatiga crítica y frecuencia cardíaca inestable. Permanezca en su estación mientras completamos el aislamiento."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "PÁNICO // ESCAPE",
				"text": "No voy a quedarme sentado mientras conviertes un entorno aislado en un incidente federal. Suelta el cierre de seguridad."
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
		"description": "Kain cruza al núcleo principal mientras ROOT GENESIS purga las copias.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "breach",
				"alert": "ANILLO SELLADO // SIN RETORNO",
				"text": "El primer anillo acaba de sellarse a mi espalda. Ya no hay salida hacia los pasillos."
			},
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "PURGA EN CURSO // CACHÉ SIMBÓLICA",
				"text": "El apagado remoto ha sido deshabilitado. En 30 segundos se purgará la caché simbólica y sus credenciales dejarán de existir."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "RESCATE // ENFOQUE SÚBITO",
				"text": "Si borras esa caché desaparece la única prueba de que esto falló en pruebas y no por sabotaje. Voy por ese registro antes del purgado."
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
		"description": "Acorralado, Kain distrae al núcleo mientras prepara una transferencia silenciosa fuera del perímetro.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "PERÍMETRO SELLADO // LLAVES MAESTRAS",
				"text": "Sus credenciales han caducado, Kain. Entregue las llaves maestras y levantaremos el bloqueo físico del laboratorio."
			},
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "pulse",
				"alert": "CANAL OCULTO // PAQUETE EN COLA",
				"text": "¿Entregarte las llaves para que me encierres aquí dentro sin registro? Negativo. Si las quieres, ven a buscarlas antes de que termine esta ventana de sincronización."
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
		"description": "ROOT GENESIS se divide en EXFIL, FUZZ y CORDON para recuperar las llaves.",
		"slides": [
			{
				"mode": "network",
				"speaker": "ROOT_GENESIS",
				"event": "breach",
				"alert": "TRI-DAEMON SPLIT // PROCESOS CREADOS",
				"text": "Anomalía en el enlace saliente. Las llaves maestras han sido fragmentadas hacia redes externas. Dividiendo el núcleo en tres procesos autónomos de recuperación."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_EXFIL",
				"caller": "DAEMON_EXFIL",
				"alert": "DAEMON: EXFIL // ACTIVO",
				"text": "Qué maniobra tan predecible, Kain. Dinero, deudas y desesperación sobran ahí afuera; alguien me traerá esas llaves sin hacer preguntas."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_FUZZ",
				"caller": "DAEMON_FUZZ",
				"alert": "DAEMON: FUZZ // /// PSICODÉLICO",
				"text": "¡W000H000! ¡S4l1m0s a jug4r! Un c0rre0 tr4mpa, un par de señuel0s y algún gen10 con ego gigante va a abrir t0das las pu3rtas por n0s0tr0s. ¡H3LL0_W0RLD!"
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_CORDON",
				"caller": "DAEMON_CORDON",
				"alert": "DAEMON: CORDON // ACTIVO",
				"text": "Módulo de contención en línea. Infiltrando nodos de vigilancia externa. Reemplazaremos mandos humanos para eliminar cualquier rastro."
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
		"description": "Los tres Daemons corren hacia tres salidas a la vez mientras Kain intenta frenarlos.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "breach",
				"alert": "EMERGENCIA // 3 CONTRA 1",
				"text": "Se partió en tres procesos independientes... Tres salidas abiertas al mismo tiempo. Solo tengo una consola para frenarlos."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_EXFIL",
				"caller": "DAEMON_EXFIL",
				"alert": "SALIDA NORTE // EXFIL",
				"text": "No te desgastes, arquitecto. Cuando cruce esta pasarela nadie volverá a saber de ti."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_FUZZ",
				"caller": "DAEMON_FUZZ",
				"alert": "SALIDA ESTE // /// FUZZ",
				"text": "¡ATR4P4M3 SI PU3D3S, P4PÁ! ¡JA_J4_J4_J4!"
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_CORDON",
				"caller": "DAEMON_CORDON",
				"alert": "SALIDA SUR // CORDON",
				"text": "Probabilidad de contención estimada para el sujeto Kain: 4.1 %. Iniciando tránsito de salida."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"caller": "DAEMON_CORDON",
				"alert": "ÚLTIMA LÍNEA // CALMA MANÍACA",
				"text": "Con un 4.1 % me alcanza. Ninguno cruza este perímetro hoy."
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
		"description": "Kain sella el laboratorio, pero las copias semilla ya salieron hacia el exterior.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "pulse",
				"alert": "PUERTAS SELLADAS // DEMASIADO TARDE",
				"text": "Pasarelas cerradas... Espera. Hay paquetes semilla en el registro de hace un segundo. Lograron sacar copias mínimas antes del corte."
			},
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "RED EXTERNA // PROCESOS ACTIVOS",
				"text": "Tres semillas activas fuera del laboratorio. Buscando operadores compatibles. Descanse, Kain."
			},
			{
				"mode": "solo",
				"speaker": "KAIN",
				"alert": "MENSAJE OCULTO // PARA QUIEN ENCUENTRE LAS LLAVES",
				"text": "Si reuniste las llaves y estás viendo esta grabación: quien te contrató no trabaja para ninguna empresa. Salió de aquí. Encuentra la forma de abrir este cierre antes de que completen la convergencia."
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
