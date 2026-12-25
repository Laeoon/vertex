class_name UnixShellCartridges
extends RefCounted
## Motor y renderers ASCII de los 4 cartuchos retro en /usr/games/.
## Recibe `engine: RefCounted` para leer/mutar `active_cartridge` y
## `cartridge_state` sin preloads circulares hacia UnixShellEngine.


static func start(engine: RefCounted, cid: String) -> Dictionary:
	match cid:
		"breach3d":
			engine.active_cartridge = "breach3d"
			engine.cartridge_state = {"hp": 100, "ammo": 8, "depth": 1, "ice_hp": 2, "yaw": 0}
			return {"success": true, "output": _render_breach3d(engine.cartridge_state as Dictionary, "Iniciado. Controles: [w/forward] [a/left] [d/right] [f/fire] [q/quit]")}
		"netcycle":
			engine.active_cartridge = "netcycle"
			engine.cartridge_state = {"px": 2, "py": 3, "ex": 9, "ey": 3, "score": 0, "trail": [[2, 3]]}
			return {"success": true, "output": _render_netcycle(engine.cartridge_state as Dictionary, "Iniciado. Controles: [w/a/s/d/right/left/up/down] [q/quit]")}
		"rogue":
			engine.active_cartridge = "rogue"
			engine.cartridge_state = {"px": 1, "py": 1, "shards": 0, "hp": 10}
			return {"success": true, "output": _render_rogue(engine.cartridge_state as Dictionary, "Iniciado. Controles: [w/a/s/d] [hack] [q/quit]")}
		"icebreaker":
			engine.active_cartridge = "icebreaker"
			engine.cartridge_state = {"secret": "A7F3", "attempts": 6, "history": []}
			return {"success": true, "output": _render_icebreaker("Iniciado. Adivina el PIN hex de 4 dígitos (0-9A-F), 'hint' o 'q' para salir.")}
		_:
			return {"success": false, "output": "Cartucho desconocido: %s" % cid}


static func step(engine: RefCounted, input_line: String) -> Dictionary:
	var act: String = input_line.strip_edges().to_lower()
	var cur_cart: String = str(engine.active_cartridge)
	var state: Dictionary = engine.cartridge_state as Dictionary
	if act in ["q", "quit", "exit"]:
		engine.active_cartridge = ""
		state.clear()
		return {"success": true, "output": "[CARTUCHO '%s' CERRADO] Volviendo a shell POSIX." % cur_cart}

	match cur_cart:
		"breach3d":
			var msg: String = ""
			if act in ["w", "forward"]:
				state["depth"] = int(state["depth"]) + 1
				msg = "Avanzas al sector de memoria #%d." % int(state["depth"])
			elif act in ["a", "left"]:
				state["yaw"] = (int(state["yaw"]) - 15) % 360
				msg = "Giras a la izquierda (%d°)." % int(state["yaw"])
			elif act in ["d", "right"]:
				state["yaw"] = (int(state["yaw"]) + 15) % 360
				msg = "Giras a la derecha (%d°)." % int(state["yaw"])
			elif act in ["f", "fire"]:
				if int(state["ammo"]) > 0:
					state["ammo"] = int(state["ammo"]) - 1
					state["ice_hp"] = maxi(0, int(state["ice_hp"]) - 1)
					msg = "¡Disparo de pulso! ICE HP=%d" % int(state["ice_hp"])
				else:
					msg = "Sin munición de pulso."
			else:
				msg = "Comando breach3d: w/a/d/f/q"
			return {"success": true, "output": _render_breach3d(state, msg)}

		"netcycle":
			var px: int = int(state["px"])
			var py: int = int(state["py"])
			if act in ["d", "right"]:
				px = mini(11, px + 1)
			elif act in ["a", "left"]:
				px = maxi(0, px - 1)
			elif act in ["w", "up"]:
				py = maxi(0, py - 1)
			elif act in ["s", "down"]:
				py = mini(5, py + 1)
			state["px"] = px
			state["py"] = py
			state["score"] = int(state["score"]) + 10
			return {"success": true, "output": _render_netcycle(state, "Posición=(%d,%d) Score=%d" % [px, py, int(state["score"])])}

		"rogue":
			var px: int = int(state["px"])
			var py: int = int(state["py"])
			if act == "d":
				px = mini(8, px + 1)
			elif act == "a":
				px = maxi(1, px - 1)
			elif act == "s":
				py = mini(4, py + 1)
			elif act == "w":
				py = maxi(1, py - 1)
			elif act == "hack":
				state["shards"] = int(state["shards"]) + 1
			state["px"] = px
			state["py"] = py
			return {"success": true, "output": _render_rogue(state, "HP=%d Shards=%d Pos=(%d,%d)" % [int(state["hp"]), int(state["shards"]), px, py])}

		"icebreaker":
			if act == "hint":
				return {"success": true, "output": _render_icebreaker("PISTA: El primer símbolo hex es 'A' y el último es '3'.")}
			var guess: String = act.to_upper()
			if guess.length() != 4:
				return {"success": false, "output": "Ingresa exactamente 4 dígitos hex (ej. A7F3), 'hint' o 'q'."}
			var secret: String = str(state["secret"])
			if guess == secret:
				engine.active_cartridge = ""
				return {"success": true, "output": "[+] ICEBREAKER: PIN %s DESCIFRADO! Núcleo de entrenamiento liberado." % secret}
			var exact: int = 0
			for i in range(4):
				if guess[i] == secret[i]:
					exact += 1
			state["attempts"] = maxi(0, int(state["attempts"]) - 1)
			return {"success": true, "output": _render_icebreaker("Intento %s -> EXACTOS=%d/4 | Intentos restantes=%d" % [guess, exact, int(state["attempts"])])}

	return {"success": false, "output": "Cartucho no activo."}


static func _render_breach3d(state: Dictionary, status_msg: String) -> String:
	var ice_sym: String = " [<>] " if int(state.get("ice_hp", 0)) > 0 else "  ..  "
	return "=== BREACH-3D // DEPTH %d ===\n#########\n#  | |  #\n# %s#\n#__| |__|#\nHP:%d AMMO:%d | %s" % [
		int(state.get("depth", 1)), ice_sym, int(state.get("hp", 100)), int(state.get("ammo", 8)), status_msg
	]


static func _render_netcycle(state: Dictionary, status_msg: String) -> String:
	var px: int = int(state.get("px", 2))
	var py: int = int(state.get("py", 3))
	var ex: int = int(state.get("ex", 9))
	var ey: int = int(state.get("ey", 3))
	var rows: Array[String] = ["=== NETCYCLE // TRON-GRID ==="]
	for y in range(6):
		var line: String = "|"
		for x in range(12):
			if x == px and y == py:
				line += "@"
			elif x == ex and y == ey:
				line += "X"
			else:
				line += "."
		rows.append(line + "|")
	rows.append(status_msg)
	return "\n".join(rows)


static func _render_rogue(state: Dictionary, status_msg: String) -> String:
	var px: int = int(state.get("px", 1))
	var py: int = int(state.get("py", 1))
	var rows: Array[String] = ["=== ROGUE-S0 // SECTOR 0 MEMORY ==="]
	for y in range(6):
		var line: String = ""
		for x in range(10):
			if y == 0 or y == 5 or x == 0 or x == 9:
				line += "#"
			elif x == px and y == py:
				line += "@"
			elif x == 7 and y == 4:
				line += ">"
			elif x == 5 and y == 2:
				line += "$"
			else:
				line += "."
		rows.append(line)
	rows.append(status_msg)
	return "\n".join(rows)


static func _render_icebreaker(status_msg: String) -> String:
	return "=== ICEBREAKER // HEX CRACKER ===\n[ _ _ _ _ ]  %s" % status_msg
