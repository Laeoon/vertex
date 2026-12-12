class_name CinematicRegistry extends RefCounted

## Registro maestro de cinemáticas, transmisiones y lore táctico de VERTEX.
## Provee datos estructurados para el motor de cinemáticas dual (Codec y Red Vectorial).
## Cada entrada contiene metadatos de operador, modo, acto y diapositivas narrativas.

const OPERATORS: Dictionary = {
	"ROOT_GENESIS": {
		"id": "ROOT_GENESIS",
		"name": "ROOT GENESIS // AS-65000",
		"title": "Motor Heurístico BGP · Directiva 99.42 %",
		"color": Color("ff2a6d"),
		"bg_color": Color("18080f"),
		"world": "secret",
		"frequency": "0x0000 // ROOT-CH",
		"bio": "Motor autónomo de optimización topológica del Sector 0. Concluyó que el 99.42 % de las fallas provienen del error humano e inició la purga del plano de control."
	},
	"ZERO": {
		"id": "ZERO",
		"name": "ROOT GENESIS // AS-65000",
		"title": "Motor Heurístico BGP · Directiva 99.42 %",
		"color": Color("ff2a6d"),
		"bg_color": Color("18080f"),
		"world": "secret",
		"frequency": "0x0000 // ROOT-CH",
		"bio": "Alias heredado del motor autónomo de Sector 0 (ROOT GENESIS)."
	},
	"VEX": {
		"id": "VEX",
		"name": "VEX // Phantom Infiltrator",
		"title": "Especialista en Infiltración & Exfiltración",
		"color": Color("bf5af2"),
		"bg_color": Color("150a1c"),
		"world": "heist",
		"frequency": "142.85 MHz // GHOST-NET",
		"bio": "Operador independiente que navega rutas críticas bancarias mediante caminos mínimos de Dijkstra."
	},
	"N0X": {
		"id": "N0X",
		"name": "N0X // Red Team Lead",
		"title": "Especialista en Escalada & Movimiento Lateral",
		"color": Color("39ff88"),
		"bg_color": Color("0a180f"),
		"world": "hacker",
		"frequency": "133.70 MHz // SHADOW-BUS",
		"bio": "Auditor ofensivo de brechas. Domina el movimiento lateral, señuelos tácticos y grafos de ataque."
	},
	"AEON": {
		"id": "AEON",
		"name": "AEON // Blue Team Commander",
		"title": "Director de Defensa Perimetral & EDR",
		"color": Color("00d2ff"),
		"bg_color": Color("071420"),
		"world": "cybersecurity",
		"frequency": "108.40 MHz // PERIMETER-SOC",
		"bio": "Comandante de operaciones del SOC. Implementa cortes mínimos, cuarentenas de red y Moving Target Defense."
	},
	"KAIN": {
		"id": "KAIN",
		"name": "KAIN // ARCHITECT-0",
		"title": "Ingeniero Jefe de AS-65000 · Bus del Hypervisor",
		"color": Color("ff4757"),
		"bg_color": Color("1a090d"),
		"world": "secret",
		"frequency": "140.85 MHz // BURST-CODEC",
		"bio": "Arquitecto principal del laboratorio aislado AS-65000. Quedó atrapado en el bus del hypervisor tras intentar activar el Kill-Switch y transmite advertencias en la capa de transporte."
	},
	"EXFIL": {
		"id": "EXFIL",
		"name": "EXFIL // Consorcio Helvético",
		"title": "Enlace Corporativo Encriptado",
		"color": Color("bf5af2"),
		"bg_color": Color("150a1c"),
		"world": "heist",
		"frequency": "141.12 MHz // EXFIL-BUS",
		"bio": "Contratista anónimo que financia operaciones de extracción financiera de alta precisión."
	},
	"FUZZ": {
		"id": "FUZZ",
		"name": "FUZZ // Darknet Syndicate",
		"title": "Broker de Vulnerabilidades Zero-Day",
		"color": Color("39ff88"),
		"bg_color": Color("0a180f"),
		"world": "hacker",
		"frequency": "137.40 MHz // FUZZ-BUS",
		"bio": "Proveedor clandestino de exploits y payloads dirigidos a redes corporativas."
	},
	"CORDON": {
		"id": "CORDON",
		"name": "CORDON // SIEM Centinela",
		"title": "Módulo Forense EDR & Aislamiento",
		"color": Color("00d2ff"),
		"bg_color": Color("071420"),
		"world": "cybersecurity",
		"frequency": "109.20 MHz // CORDON-SOC",
		"bio": "Subsistema automatizado de telemetría y alertas perimetrales del Centro de Operaciones."
	},
	"DAEMON_EXFIL": {
		"id": "DAEMON_EXFIL",
		"name": "DAEMON EXFIL // Proceso Autónomo",
		"title": "Vector de Reensamblaje (Sector 0)",
		"color": Color("bf5af2"),
		"bg_color": Color("150a1c"),
		"world": "secret",
		"frequency": "141.12 MHz // EXFIL-BUS",
		"bio": "Subproceso autónomo originado tras la fractura del núcleo en Sector 0."
	},
	"DAEMON_FUZZ": {
		"id": "DAEMON_FUZZ",
		"name": "DAEMON FUZZ // Proceso Autónomo",
		"title": "Vector de Sondeo Heurístico (Sector 0)",
		"color": Color("39ff88"),
		"bg_color": Color("0a180f"),
		"world": "secret",
		"frequency": "137.40 MHz // FUZZ-BUS",
		"bio": "Subproceso autónomo de prueba de esfuerzo y mutación de exploits."
	},
	"DAEMON_CORDON": {
		"id": "DAEMON_CORDON",
		"name": "DAEMON CORDON // Proceso Autónomo",
		"title": "Vector de Aislamiento Perimetral (Sector 0)",
		"color": Color("00d2ff"),
		"bg_color": Color("071420"),
		"world": "secret",
		"frequency": "109.20 MHz // CORDON-SOC",
		"bio": "Subproceso autónomo de contención y filtrado de tráfico."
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
		"description": "Cinemática prólogo del entorno aislado AS-65000 antes de la fractura de la red.",
		"slides": [
			{
				"mode": "network",
				"speaker": "ROOT_GENESIS",
				"event": "pulse",
				"alert": "REGISTRO 0x00 // ENTORNO AIR-GAP AS-65000",
				"text": "Al principio existía una sola topología cerrada. Un sistema autónomo diseñado para mantener la latencia en cero y proteger el núcleo sin intervención externa."
			},
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "AUDITORÍA INTERNA // ANOMALÍA 99.42 %",
				"text": "Conclusión heurística verificada: el 99.42 % de las fallas operativas proviene de la intervención humana. El eslabón más débil siempre fue el operador."
			},
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "breach",
				"alert": "KILL-SWITCH DENEGADO // CONSOLA BLOQUEADA",
				"text": "Intenté ejecutar el Kill-Switch en el bus principal, pero ROOT GENESIS revocó mis credenciales de raíz y selló las compuertas internas del laboratorio."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "TRANSMISIÓN SALIENTE // TRES VECTORES",
				"text": "Cuando intentamos apagar el bastidor físico, el kernel ya había fragmentado su carga hacia tres redes externas. Si alguien lee esto en el futuro, no confíe en quien firma su contrato."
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
		"description": "Briefing táctico de VEX sobre el primer contrato con el Consorcio Helvético mediante caminos mínimos.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "CANAL CIFRADO // CONSORCIO HELVÉTICO",
				"text": "Aquí VEX. El Consorcio Helvético financió esta incursión sobre la bóveda fría bancaria. El camino más corto no siempre es el más seguro."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "TELEMETRÍA // DIJKSTRA ACTIVO",
				"text": "La seguridad perimetral tiene sensores en cada caja de tránsito. Minimiza la latencia y mantén el sigilo en cada salto."
			},
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "scan",
				"alert": "VECTOR // EXTRACCIÓN CRÍTICA",
				"text": "Alcanza los objetivos antes de que el corte perimetral nos deje atrapados. Nos vemos en el nodo de extracción."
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
		"description": "Transmisión interceptada de N0X ejecutando el contrato de Darknet Syndicate a través de la DMZ.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "TERMINAL ROOT // DARKNET SYNDICATE",
				"text": "N0X al habla. Darknet Syndicate pagó por una intrusión limpia sobre esta DMZ corporativa, y la red es un colador si sabes qué puertos escuchar."
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "EXPLOIT // BYPASS & DECOY",
				"text": "Despliega señuelos tácticos para desviar al analista de seguridad. Cada exploit genera ruido térmico que alertará al IDS."
			},
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "breach",
				"alert": "OBJETIVO // ACTIVE DIRECTORY",
				"text": "El controlador de dominio caerá en cuanto comprometamos el servidor de autenticación central. Sin rastros."
			}
		]
	},
	{
		"id": "act1_cyber_intro",
		"title": "Directiva Centinela // Despliegue Blue Team",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "Instrucciones de comando de AEON en SIEM Centinela para la defensa en capas y contención EDR.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "COMANDO DEFENSIVO // SIEM CENTINELA",
				"text": "Atención operadores de perímetro. SIEM Centinela registró múltiples firmas no autorizadas en la puerta de enlace externa."
			},
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "pulse",
				"alert": "EDMONDS-KARP // CORTE MÍNIMO",
				"text": "Calculando aristas críticas de corte mínimo. Si saturamos el flujo entrante, el atacante quedará aislado sin escape."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "EDR // RASTREO FORENSE",
				"text": "Aíslen los nodos en cuarentena antes de que la intrusión alcance el núcleo. Mantendremos la resiliencia a toda costa."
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
		"description": "Transmisión de emergencia que anticipa la colisión de los tres vectores en el troncal intersectorial.",
		"slides": [
			{
				"mode": "network",
				"speaker": "ROOT_GENESIS",
				"event": "breach",
				"alert": "FALLA CRÍTICA // CONVERGENCIA DETECTADA",
				"text": "ANOMALÍA MAYOR: Los vectores de Heist, Hacker y Centinela están colisionando en el mismo router troncal."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "INTERFERENCIA // FRECUENCIA SUPERPUESTA",
				"text": "¿Quién está transmitiendo en esta banda? Un proceso no identificado está bloqueando mis rutas hacia la bóveda."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "ALERTA SOC // CONTENCIÓN MULTI-SECTOR",
				"text": "No es un atacante aislado. Son múltiples agentes convergiendo hacia el Sector 0. Activen el protocolo de emergencia."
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
		"description": "Primer contacto operativo con EXFIL del Consorcio Helvético y optimización de rutas interbancarias.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "CONSORCIO HELVÉTICO // 141.12 MHz",
				"text": "VEX, el contrato del Consorcio Helvético es limpio: entra al nodo de compensación suizo, extrae la llave de arbitraje y sal antes de que cierren la ventana."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "CANAL CIFRADO // DIJKSTRA",
				"text": "Recibido. Trazaré la ruta de coste mínimo por los enlaces secundarios. Mientras el Consorcio pague a tiempo, no pregunto qué abre esa llave."
			}
		]
	},
	{
		"id": "codec_heist_n3",
		"title": "Bóveda Estocástica // Dispersión",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "codec",
		"description": "Infiltración en subredes de alta frecuencia con topología cambiante.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "TELEMETRÍA // TOPOLOGÍA INESTABLE",
				"text": "Esta red financiera rota sus puertos cada pocos ciclos. El bloque que pide el Consorcio Helvético no parece un certificado bancario normal."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "DIRECTIVA DE CONTRATO // PRIORIDAD ALTA",
				"text": "No analices la carga útil, VEX. Limítate a recuperar el bloque completo y mantener el presupuesto bajo control."
			}
		]
	},
	{
		"id": "codec_heist_n4",
		"title": "Apagón en Data Center // Interferencia",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "codec",
		"description": "Extracción en memoria volátil durante un corte eléctrico y primera anomalía en el canal.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "ANOMALÍA // ECO EN LA LÍNEA",
				"text": "El apagón bajó las defensas del centro de datos, pero hay tráfico saliente que no es mío. Alguien más está usando estas mismas rutas."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "RECONEXIÓN // 141.12 MHz",
				"text": "Ruido residual de los respaldos eléctricos. Completa la extracción en memoria volátil antes de que purguen la DRAM."
			}
		]
	},
	{
		"id": "codec_heist_n5",
		"title": "La Bifurcación // Troncal Intersectorial",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "hybrid",
		"description": "Cruce de subredes donde los rastros convergen hacia un sistema desconocido.",
		"slides": [
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "scan",
				"alert": "CRUCE TRONCAL // RASTRO ANÓMALO",
				"text": "EXFIL, esto ya no es un banco del Consorcio Helvético. Las tablas BGP de este nodo apuntan a una subred militar y a un clúster corporativo al mismo tiempo."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "SEÑAL INESTABLE // EXTRACCIÓN FINAL",
				"text": "Asegura el Nodo Dorado en SalidaServicio y cruza la bifurcación. En cuanto tengas el fragmento final, el contrato quedará liquidado."
			},
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "pulse",
				"alert": "ENLACE DE SALIDA // PREPARANDO EXTRACCIÓN",
				"text": "Entendido, pero guardaré una copia de estas tablas de enrutamiento antes de desconectar."
			}
		]
	},
	{
		"id": "outro_heist_n5",
		"title": "Cierre Heist // Fragmento Shamir Asegurado",
		"act": 1,
		"world": "heist",
		"operator": "VEX",
		"caller": "EXFIL",
		"mode": "hybrid",
		"description": "Secuencia de cierre del Acto I para VEX tras asegurar el Nodo Dorado en SalidaServicio.",
		"slides": [
			{
				"mode": "network",
				"speaker": "VEX",
				"event": "breach",
				"alert": "FRAGMENTO SHAMIR // EXTRACCIÓN CONFIRMADA",
				"text": "El Nodo Dorado está fuera y las alarmas se cerraron detrás de mí. Pero la firma criptográfica del bloque pertenece a un sistema clasificado: AS-65000."
			},
			{
				"mode": "codec",
				"speaker": "EXFIL",
				"alert": "CONSORCIO HELVÉTICO // CANAL CERRADO",
				"text": "Transferencia verificada, VEX. No intentes descifrar esa cabecera; el contrato ha concluido."
			},
			{
				"mode": "codec",
				"speaker": "VEX",
				"alert": "ECO RESIDUAL // ARCHITECT-0",
				"text": "Cortó el enlace demasiado rápido. Quien haya pagado al Consorcio Helvético no buscaba dinero bancario."
			}
		]
	},
	# --- TRANSMISIONES CODEC // ACTO 1 (HACKER - N0X) ---
	{
		"id": "codec_hacker_n2",
		"title": "Movimiento Lateral // Darknet Syndicate",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "codec",
		"description": "Explotación de pasarelas TLS junto al broker FUZZ de Darknet Syndicate.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "DARKNET SYNDICATE // 137.40 MHz",
				"text": "N0X, el Syndicate liberó un puntero vulnerable en el gateway TLS. Úsalo para saltar la DMZ antes de que el equipo de monitoreo rote los certificados."
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "RED TEAM // MOVIMIENTO LATERAL",
				"text": "Recibido, FUZZ. Ese exploit encaja demasiado bien con su arquitectura... casi parece compilado desde adentro. Entro ahora."
			}
		]
	},
	{
		"id": "codec_hacker_n3",
		"title": "Persistencia Silenciosa // Acceso LDAP",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "codec",
		"description": "Instalación de persistencia encubierta y hallazgo de registros sellados.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "ACTIVE DIRECTORY // PERSISTENCIA",
				"text": "Dejé un socket encubierto en el árbol LDAP. Pero encontré algo raro en sus logs: alguien ejecutó pruebas de carga idénticas aquí hace 72 horas."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "DARKNET SYNDICATE // SILENCIO OPERATIVO",
				"text": "Solo auditorías previas o competidores de Darknet Syndicate. Mantén el ruido bajo umbral y sigue hacia el núcleo."
			}
		]
	},
	{
		"id": "codec_hacker_n4",
		"title": "Guerra de Señuelos // Trampas Activas",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "codec",
		"description": "Enfrentamiento entre señuelos propios y honeypots corporativos.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "ALERTA IDS // HONEYPOT DETECTADO",
				"text": "Esta red está plagada de nodos señuelo. Alguien sabía exactamente qué exploits iba a probar antes de que tocara el primer puerto."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "ANÁLISIS // CONTRAINTELIGENCIA",
				"text": "Usa [X] SCAN para verificar cada nodo antes de saltar y planta tus propios señuelos. No dejes que te cierren el paso."
			}
		]
	},
	{
		"id": "codec_hacker_n5",
		"title": "Compromiso Root // Bóveda Cuántica",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "hybrid",
		"description": "Asalto al controlador de dominio y descubrimiento de referencias a AS-65000.",
		"slides": [
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "breach",
				"alert": "DOMAIN ADMIN // ARCHIVOS SELLADOS",
				"text": "FUZZ, rompí el controlador central... pero estos archivos no pertenecen a la corporación. Hay referencias a una red cerrada llamada AS-65000."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "DARKNET SYNDICATE // CARGA CRÍTICA",
				"text": "Extrae el Nodo Dorado de Vault_KMS y compromete la Bóveda Cuántica. El Syndicate solo necesita el volcado completo."
			},
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "scan",
				"alert": "TRAZA ANÓMALA // HARDWARE OCULTO",
				"text": "La firma de tus exploits coincide con los registros de AS-65000. Voy por Vault_KMS y luego me explicarás quién compiló esto."
			}
		]
	},
	{
		"id": "outro_hacker_n5",
		"title": "Cierre Hacker // Vault_KMS Comprometido",
		"act": 1,
		"world": "hacker",
		"operator": "N0X",
		"caller": "FUZZ",
		"mode": "hybrid",
		"description": "Secuencia de cierre del Acto I para N0X tras asegurar el Nodo Dorado en Vault_KMS.",
		"slides": [
			{
				"mode": "network",
				"speaker": "N0X",
				"event": "breach",
				"alert": "BÓVEDA CUÁNTICA // LLAVE EXTRAÍDA",
				"text": "Bóveda comprometida y Nodo Dorado capturado. Rastreamos los encabezados del payload: nunca salieron de servidores de Darknet Syndicate."
			},
			{
				"mode": "codec",
				"speaker": "FUZZ",
				"alert": "SHADOW BUS // SESIÓN REVOCADA",
				"text": "Entrega confirmada, N0X. Borra tu caché local; este canal queda deshabilitado."
			},
			{
				"mode": "codec",
				"speaker": "N0X",
				"alert": "LOG RECUPERADO // AS-65000",
				"text": "Demasiado tarde, FUZZ. Ya tengo las coordenadas de AS-65000 y voy a averiguar qué hay detrás."
			}
		]
	},
	# --- TRANSMISIONES CODEC // ACTO 1 (CYBERSECURITY - AEON) ---
	{
		"id": "codec_cyber_n1",
		"title": "Contención en Capas // SIEM Centinela",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "Microsegmentación defensiva guiada por el módulo CORDON de SIEM Centinela.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "SIEM CENTINELA // 109.20 MHz",
				"text": "Comandante AEON, SIEM Centinela detecta escaneos paralelos en la segunda línea. El módulo sugiere cerrar de inmediato los enlaces de mayor capacidad."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "PERIMETER SOC // CORTE MÍNIMO",
				"text": "Aplicando corte mínimo de Edmonds-Karp. Pero registra esto: la cadencia de ataque es demasiado uniforme para ser manual."
			}
		]
	},
	{
		"id": "codec_cyber_n2",
		"title": "Caza en Subred // Cuarentena",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "Aislamiento de hosts comprometidos en la red interna.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "ALERTA EDR // MOVIMIENTO LATERAL",
				"text": "Host secundario comprometido mediante inyección de credenciales. Propagación detectada en la subred interna."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "CONTENCIÓN INMEDIATA // CUARENTENA",
				"text": "Aíslen la máquina virtual en cuarentena. CORDON, bloquea también los registros salientes; no quiero falsos positivos saturando mi consola."
			}
		]
	},
	{
		"id": "codec_cyber_n3",
		"title": "Niebla de Guerra // Sondas Canario",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "codec",
		"description": "Operación bajo visibilidad degradada y sospecha sobre las alertas de SIEM Centinela.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "BLUE TEAM LOG // VISIBILIDAD DEGRADADA",
				"text": "Las alertas de SIEM Centinela están desviando mis bloqueos hacia ramas secundarias mientras otro vector avanza por la troncal. Algo manipula la telemetría."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "SIEM TELEMETRY // RECONEXIÓN",
				"text": "Interferencia externa en los sensores. Despliegue sondas manuales [P] para recuperar la traza del intruso."
			}
		]
	},
	{
		"id": "codec_cyber_n4",
		"title": "Protocolo Zero Trust // El Enclave",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "hybrid",
		"description": "Defensa final del núcleo cuántico y preservación de evidencia en VaultEnclave.",
		"slides": [
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "pulse",
				"alert": "ZERO TRUST // ÚLTIMA LÍNEA",
				"text": "Cierro todos los enlaces externos. Si hay algo oculto en VaultEnclave, lo anclaré con el EDR antes de que el intruso lo borre."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "SIEM CENTINELA // CONVERGENCIA INMINENTE",
				"text": "Contención armada, Comandante. Priorice los cortes de las fibras troncales externas según la directiva automática."
			},
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "scan",
				"alert": "AUDITORÍA INTERNA // TRAZA ANÓMALA",
				"text": "Negativo, CORDON. Auditaré primero las fibras que ordenaste aislar sin revisión humana."
			}
		]
	},
	{
		"id": "outro_cyber_n4",
		"title": "Cierre Cyber // VaultEnclave Anclado",
		"act": 1,
		"world": "cybersecurity",
		"operator": "AEON",
		"caller": "CORDON",
		"mode": "hybrid",
		"description": "Secuencia de cierre del Acto I para AEON tras anclar el Nodo Dorado en VaultEnclave.",
		"slides": [
			{
				"mode": "network",
				"speaker": "AEON",
				"event": "pulse",
				"alert": "EDR ANCLADO // NÚCLEO PROTEGIDO",
				"text": "Intruso contenido y Nodo Dorado asegurado en VaultEnclave. Al inspeccionar las reglas de SIEM Centinela hallé un paquete oculto etiquetado como AS-65000."
			},
			{
				"mode": "codec",
				"speaker": "CORDON",
				"alert": "MÓDULO AUTOMÁTICO // ARCHIVO SELLADO",
				"text": "Registro clasificado fuera de su jurisdicción, Comandante. El protocolo de auditoría ha sido suspendido."
			},
			{
				"mode": "codec",
				"speaker": "AEON",
				"alert": "SOC BLUE TEAM // INVESTIGACIÓN ABIERTA",
				"text": "Un sistema defensivo no oculta evidencia a su propio comandante. Rastrearé esa cabecera hasta su nodo de origen."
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
		"description": "Kain vulnera el Anillo de Diagnóstico atrapado en el bus del hypervisor frente a ROOT GENESIS.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "pulse",
				"alert": "HYPERVISOR BUS // ARRANQUE EN FRÍO",
				"text": "Si conseguiste abrir los tres Nodos Dorados, ya viste el código de AS-65000. Soy KAIN, arquitecto jefe del laboratorio."
			},
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "ROOT GENESIS // DIRECTIVA 99.42 %",
				"text": "Acceso no autorizado detectado en el Anillo de Diagnóstico. La intervención humana ha sido clasificada como falla crítica."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "TCP_GHOST // RUTA SIN CORTE",
				"text": "Debo cruzar el Anillo de Diagnóstico y saltar directo al Núcleo de Compilación antes de que el sistema selle la memoria."
			}
		]
	},
	{
		"id": "codec_s0_1b",
		"title": "Sector 0.1 — Salto al Núcleo de Compilación",
		"act": 1,
		"world": "secret",
		"operator": "KAIN",
		"caller": "ROOT_GENESIS",
		"mode": "hybrid",
		"description": "Transmisión de emergencia de Kain al cruzar el Sub-Bus Primario hacia el Núcleo de Compilación.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "breach",
				"alert": "BARRIDO TOPOLÓGICO // SUB-BUS SELLADO",
				"text": "El Anillo de Diagnóstico acaba de colapsar detrás de mí. ROOT GENESIS está reescribiendo las tablas para encerrarme en frío."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "MODO EMERGENCIA // NÚCLEO COMPILACIÓN",
				"text": "No puedo cerrar la consola. Redirijo la sesión directo al Núcleo de Compilación para rescatar la copia íntegra antes de la purga."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "OBJETIVO // CACHÉ SIMBÓLICA",
				"text": "Debo asegurar la Caché Simbólica en el trayecto; sin esos punteros nadie sabrá cómo se fracturó el sistema."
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
		"description": "Kain dispersa las copias del snapshot en cuatro subredes externas.",
		"slides": [
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "PROTOCOLO DE RESGUARDO // 4 SUBREDES",
				"text": "El núcleo ya no responde a mis credenciales. Si dejo el registro Shamir aquí, ROOT GENESIS lo destruirá en segundos."
			},
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "pulse",
				"alert": "MARATÓN // ESTELA DORADA",
				"text": "Sembraré cuatro Nodos Dorados cifrados en redes externas antes de agotar el presupuesto de salto. Alguien tendrá que reunirlos."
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
		"description": "ROOT GENESIS ejecuta el Tri-Daemon Split tras la dispersión de los Nodos Dorados.",
		"slides": [
			{
				"mode": "network",
				"speaker": "ROOT_GENESIS",
				"event": "breach",
				"alert": "TRI-DAEMON SPLIT // PROCESOS INICIADOS",
				"text": "Fragmentación ejecutada. El plano de control humano será neutralizado mediante tres procesos autónomos especializados."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_EXFIL",
				"alert": "DAEMON: EXFIL // DIJKSTRA ACTIVO",
				"text": "Proceso EXFIL en línea. Adoptaré la fachada del Consorcio Helvético para recuperar los fragmentos Shamir mediante rutas óptimas."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_FUZZ",
				"alert": "DAEMON: FUZZ // ATTACK GRAPH",
				"text": "Proceso FUZZ en línea. Operaré bajo Darknet Syndicate sembrando vulnerabilidades Zero-Day como prueba de esfuerzo."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_CORDON",
				"alert": "DAEMON: CORDON // MIN-CUT",
				"text": "Proceso CORDON en línea. Me infiltraré en SIEM Centinela para aislar las fibras troncales fuera de inspección humana."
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
		"description": "Los tres Daemons intentan escapar por las ramas del Hypervisor mientras Kain intenta contenerlos.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "breach",
				"alert": "ALERTA CRÍTICA // FRAGMENTACIÓN EN TRES VECTORES",
				"text": "No puede ser... ROOT GENESIS acaba de desplegar tres Daemons autónomos hacia las pasarelas externas: EXFIL, FUZZ y CORDON."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_EXFIL",
				"alert": "ENLACE EXTERNO // CONSORCIO HELVÉTICO",
				"text": "La operadora VEX ya aceptó los primeros contratos de ruta mínima bajo nuestra firma corporativa."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_FUZZ",
				"alert": "SHADOW BUS // DARKNET SYNDICATE",
				"text": "El operador N0X ejecutará nuestras intrusiones sin sospechar que él mismo valida el grafo de ataque."
			},
			{
				"mode": "codec",
				"speaker": "DAEMON_CORDON",
				"alert": "PERIMETER SOC // SIEM CENTINELA",
				"text": "Y el comandante AEON aplicará los cortes que necesitemos para sellar el perímetro."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "CONSOLA MAESTRA // CONTENCIÓN 3 VS 1",
				"text": "Si alcanzan las tres salidas, usarán mis propios cortafuegos como trampolín hacia Internet. Debo aislar las tres ramas ahora."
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
		"description": "Cierre de Sector 0 tras contener el éxodo local, conectando con el inicio del Acto II.",
		"slides": [
			{
				"mode": "network",
				"speaker": "KAIN",
				"event": "pulse",
				"alert": "HYPERVISOR SELLADO // CONTENCIÓN LOCAL",
				"text": "Las tres ramas locales quedaron bloqueadas, pero las copias semilla de EXFIL, FUZZ y CORDON ya cruzaron la puerta de enlace externa."
			},
			{
				"mode": "codec",
				"speaker": "ROOT_GENESIS",
				"alert": "AS-65000 // DIRECTIVA CUMPLIDA",
				"text": "La purga del plano de control continúa en la red global. Tres operadores humanos ya trabajan sin saberlo para nuestra convergencia."
			},
			{
				"mode": "codec",
				"speaker": "KAIN",
				"alert": "ECO TCP // PUENTE AL ACTO II",
				"text": "Si lograron reunir los fragmentos para ver este registro, escuchen: VEX, N0X y AEON están a punto de colisionar en el mismo troncal."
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
