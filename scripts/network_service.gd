extends Node

const DEFAULT_PORT: int = 24567
const MAX_REMOTE_PLAYERS: int = 3

var network_enabled: bool = false
var _peer: ENetMultiplayerPeer

func host_game(port: int = DEFAULT_PORT) -> int:
	leave_game()
	var candidate := ENetMultiplayerPeer.new()
	var result: int = candidate.create_server(port, MAX_REMOTE_PLAYERS)
	if result != OK:
		return result
	_peer = candidate
	multiplayer.multiplayer_peer = _peer
	network_enabled = true
	return OK

func join_game(address: String, port: int = DEFAULT_PORT) -> int:
	leave_game()
	var clean_address: String = address.strip_edges()
	if clean_address.is_empty():
		return ERR_INVALID_PARAMETER
	var candidate := ENetMultiplayerPeer.new()
	var result: int = candidate.create_client(clean_address, port)
	if result != OK:
		return result
	_peer = candidate
	multiplayer.multiplayer_peer = _peer
	network_enabled = true
	return OK

func leave_game() -> void:
	network_enabled = false
	_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
