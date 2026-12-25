class_name UnixShellNetwork
extends RefCounted
## Comandos de red y telemetría táctica sobre el grafo vivo para UnixShellEngine.
## Módulo stateless: recibe `game_context: Object` para evitar preloads circulares.

const DefensivePathfinderClass = preload("res://core/agents/defensive_pathfinder.gd")

const PROTOCOL_PORT_MAP: Dictionary = {
	"SSH": "22/tcp   open  ssh",
	"DNS": "53/udp   open  dns",
	"HTTP": "80/tcp   open  http",
	"BGP": "179/tcp  open  bgp",
	"LDAP": "389/tcp  open  ldap",
	"HTTPS": "443/tcp  open  https",
	"QUIC": "443/udp  open  quic",
	"VPN": "1194/udp open  openvpn",
	"SQL": "3306/tcp open  mysql",
	"INTERNAL": "8443/tcp open  vertex-mesh",
	"TCP": "8080/tcp open  tcp-relay",
	"TLS": "8443/tcp open  tls-tunnel",
}


static func handle_command(cmd: String, args: Array[String], game_context: Object) -> Dictionary:
	var has_live_graph: bool = game_context != null and game_context.get("graph") != null
	match cmd:
		"status":
			if game_context != null:
				var t: Variant = game_context.get("turn")
				var ppos: Variant = game_context.get("player_pos")
				var epos: Variant = game_context.get("enemy_pos")
				var def_mode: bool = bool(game_context.get("defender_mode"))
				var mp: Variant = game_context.get("movement_points")
				var max_mp: Variant = game_context.get("max_movement_points")
				var be: Variant = game_context.get("blocked_edges")
				var blk_cnt: int = (be as Dictionary).size() if (be is Dictionary) else ((be as Array).size() if (be is Array) else 0)
				return {
					"success": true,
					"output": "STATUS: Turno=%s | Modo=%s | Pos=%s | Intruso=%s\nPRESUPUESTO=%s/%s | BLOQUEOS=%d" % [
						str(t),
						"DEFENSA" if def_mode else ("HACKER" if bool(game_context.get("hacker_mode")) else "INCURSIÓN"),
						str(ppos), str(epos), str(mp), str(max_mp), blk_cnt
					]
				}
			return {"success": false, "output": "ERR: No hay sesión táctica activa."}
		"traceroute":
			if has_live_graph:
				return live_traceroute(args, game_context)
			return {"success": true, "output": "traceroute to 10.0.4.1, 30 hops max\n 1 gateway.root (10.0.0.1)  0.412 ms  0.389 ms\n 2 dmz.firewall.internal (10.0.4.1)  1.102 ms  1.089 ms"}
		"nmap", "scan":
			if args.is_empty():
				return {"success": false, "output": "Uso: %s <nodo>" % cmd}
			if has_live_graph:
				var live_nmap_res: Dictionary = live_nmap(args[0], game_context)
				if not live_nmap_res.is_empty():
					return live_nmap_res
			var target: String = args[0]
			return {"success": true, "output": "Starting Nmap 7.94 ( https://nmap.org )\nNmap scan report for %s (192.168.1.100)\nHost is up (0.0012s latency).\nPORT     STATE SERVICE\n22/tcp   open  ssh\n80/tcp   open  http\n443/tcp  open  https\n65001/tcp open bgp\nNmap done: 1 IP address (1 host up) scanned in 0.23 seconds." % target}
		"netstat":
			if has_live_graph:
				return live_netstat(game_context)
			return {"success": true, "output": "Active Internet connections (w/o servers)\nProto Recv-Q Send-Q Local Address           Foreign Address         State\ntcp        0      0 10.0.0.1:22             10.0.4.1:51220          ESTABLISHED\ntcp        0      0 10.0.0.1:65001          192.168.1.100:65001     ESTABLISHED"}
		"ping":
			var target: String = args[0] if args.size() > 0 else "gateway.root"
			if has_live_graph and args.size() > 0:
				var live_ping_res: Dictionary = live_ping(target, game_context)
				if not live_ping_res.is_empty():
					return live_ping_res
			return {"success": true, "output": "PING %s (10.0.0.1) 56(84) bytes of data.\n64 bytes from %s: icmp_seq=1 ttl=64 time=0.412 ms\n64 bytes from %s: icmp_seq=2 ttl=64 time=0.389 ms\n--- %s ping statistics ---\n2 packets transmitted, 2 received, 0%% packet loss, time 1002ms" % [target, target, target, target]}
		"ifconfig", "ip":
			return {"success": true, "output": "eth0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST> mtu 1500\n        inet 10.0.0.1  netmask 255.255.255.0  broadcast 10.0.0.255\n        inet6 fe80::42:ff:fe00:1  prefixlen 64  scopeid 0x20<link>\n        RX packets 1420  bytes 128450 (125.4 KiB)\n        TX packets 1310  bytes 115200 (112.5 KiB)"}
		_:
			return {"success": true, "output": "Red operacional nominal."}


static func live_traceroute(args: Array[String], game_context: Object) -> Dictionary:
	var graph: Variant = game_context.get("graph")
	var runtime: Variant = game_context.get("runtime")
	var player_pos: StringName = StringName(str(game_context.get("player_pos")))
	var chain: Array[StringName] = [player_pos]
	if args.size() > 0:
		chain.append(StringName(args[0]))
	else:
		var wps: Variant = game_context.get("waypoints")
		var wp_idx: int = int(game_context.get("current_waypoint_idx"))
		if wps is Array:
			for i in range(maxi(0, wp_idx), (wps as Array).size()):
				chain.append(StringName(str((wps as Array)[i])))
		chain.append(StringName(str(game_context.get("target_node"))))

	var full_nodes: Array[StringName] = []
	var total_cost: float = 0.0
	var hop_lines: Array[String] = ["TRACEROUTE TÁCTICO (sin penalización de estrellas):"]
	var hop_num: int = 1
	for i in range(chain.size() - 1):
		var seg: Dictionary = DefensivePathfinderClass.find_path_with_cost(graph, chain[i], chain[i + 1], runtime)
		if not bool(seg.get("reachable", false)):
			return {"success": false, "output": "TRACEROUTE: Sin ruta continua hacia %s (enlaces bloqueados o nodo inexistente)." % str(chain[i + 1])}
		var p: Array = seg.get("path", [])
		total_cost += float(seg.get("cost", 0.0))
		for k in range(p.size()):
			if full_nodes.is_empty() or full_nodes[full_nodes.size() - 1] != p[k]:
				full_nodes.append(p[k])
			if k < p.size() - 1:
				var e_info: Dictionary = find_edge_info(graph, p[k], p[k + 1])
				hop_lines.append("  %2d  %s -> %s  [cost=%.1f | %s]" % [
					hop_num, str(p[k]), str(p[k + 1]),
					float(e_info.get("cost", 1.0)), str(e_info.get("protocol", "TCP"))
				])
				hop_num += 1

	var max_mp: int = int(game_context.get("max_movement_points"))
	var cur_mp: int = int(game_context.get("movement_points"))
	var budget_str: String = "%d/%d" % [cur_mp, max_mp] if max_mp > 0 else "ILIMITADO"
	var status_str: String = "VIABLE" if (max_mp <= 0 or total_cost <= float(cur_mp)) else "ALERTA: PRESUPUESTO INSUFICIENTE"
	hop_lines.append("COSTE TOTAL ESTIMADO: %.1f | SALTOS: %d | PRESUPUESTO: %s | ESTADO: %s" % [
		total_cost, maxi(0, full_nodes.size() - 1), budget_str, status_str
	])
	return {"success": true, "output": "\n".join(hop_lines), "side_effects": {"traceroute_cost": total_cost}}


static func live_nmap(node_arg: String, game_context: Object) -> Dictionary:
	var graph: Variant = game_context.get("graph")
	var nid: StringName = StringName(node_arg)
	var node_res: Variant = graph.get_node_by_id(nid) if graph.has_method("get_node_by_id") else null
	if node_res == null:
		return {}

	var det: float = float(node_res.metadata.get("detection_chance", 0.0))
	var has_fw: bool = bool(node_res.metadata.get("has_firewall", false))
	var is_decoy: bool = bool(node_res.metadata.get("is_decoy", false))
	var lines: Array[String] = [
		"Nmap Tactical Scan for %s (%s)" % [str(nid), str(node_res.display_name)],
		"RIESGO DETECCIÓN: %d%% | FIREWALL: %s | TRAMPA/DECOY: %s" % [
			int(round(det * 100.0)), "SÍ" if has_fw else "NO", "ALERTA" if is_decoy else "NO"
		],
		"PORT     STATE SERVICE       EDGE"
	]

	var runtime: Variant = game_context.get("runtime")
	for e in graph.edges:
		if e == null:
			continue
		if e.from_id == nid or e.to_id == nid:
			var proto: String = str(e.protocol).to_upper()
			var port_desc: String = str(PROTOCOL_PORT_MAP.get(proto, "9000/tcp open  custom"))
			var blocked: bool = false
			if runtime != null and runtime.has_method("get_transit_cost"):
				blocked = is_inf(float(runtime.get_transit_cost(e.from_id, e.to_id)))
			lines.append("%s  (%s -> %s cost=%.1f %s)" % [
				port_desc, str(e.from_id), str(e.to_id), e.transit_cost, "BLOCKED" if blocked else "OPEN"
			])

	var effects: Dictionary = {}
	if bool(game_context.get("hacker_mode")) and game_context.get("hacker_state") is Dictionary:
		var hs: Dictionary = game_context.get("hacker_state")
		if hs.has("scanned_nodes") and hs["scanned_nodes"] is Dictionary:
			(hs["scanned_nodes"] as Dictionary)[str(nid)] = true
			effects["tactical_scan"] = str(nid)
			lines.append("[+] Telemetría Hacker registrada en %s (0 ruido generado)." % str(nid))

	return {"success": true, "output": "\n".join(lines), "side_effects": effects}


static func live_netstat(game_context: Object) -> Dictionary:
	var graph: Variant = game_context.get("graph")
	var be: Variant = game_context.get("blocked_edges")
	var blk_cnt: int = (be as Dictionary).size() if (be is Dictionary) else ((be as Array).size() if (be is Array) else 0)
	var lines: Array[String] = [
		"CONEXIONES: %d nodos, %d enlaces totales | BLOQUEOS ACTIVOS: %d" % [graph.nodes.size(), graph.edges.size(), blk_cnt]
	]
	var player_pos: StringName = StringName(str(game_context.get("player_pos")))
	var runtime: Variant = game_context.get("runtime")
	for e in graph.edges:
		if e != null and e.from_id == player_pos:
			var blocked: bool = runtime != null and is_inf(float(runtime.get_transit_cost(e.from_id, e.to_id)))
			lines.append("  %s -> %s  [cost=%.1f cap=%.1f %s] %s" % [
				str(e.from_id), str(e.to_id), e.transit_cost, e.mitigation_capacity,
				str(e.protocol), "BLOCKED" if blocked else "ESTABLISHED"
			])
	return {"success": true, "output": "\n".join(lines)}


static func live_ping(node_arg: String, game_context: Object) -> Dictionary:
	var graph: Variant = game_context.get("graph")
	var nid: StringName = StringName(node_arg)
	if not graph.has_method("get_node_by_id") or graph.get_node_by_id(nid) == null:
		return {}
	var player_pos: StringName = StringName(str(game_context.get("player_pos")))
	var runtime: Variant = game_context.get("runtime")
	var res: Dictionary = DefensivePathfinderClass.find_path_with_cost(graph, player_pos, nid, runtime)
	if not bool(res.get("reachable", false)):
		return {"success": false, "output": "PING %s: 100%% packet loss (Destination Host Unreachable from %s)" % [node_arg, str(player_pos)]}
	var hops: int = maxi(0, (res["path"] as Array).size() - 1)
	var cost: float = float(res.get("cost", 0.0))
	return {"success": true, "output": "PING %s desde %s: ALCANZABLE (%d saltos, coste=%.1f, 0%% packet loss)" % [node_arg, str(player_pos), hops, cost]}


static func find_edge_info(graph: Variant, from_id: StringName, to_id: StringName) -> Dictionary:
	for e in graph.edges:
		if e != null and e.from_id == from_id and e.to_id == to_id:
			return {"cost": e.transit_cost, "protocol": str(e.protocol)}
	return {"cost": 1.0, "protocol": "TCP"}
