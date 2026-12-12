extends RefCounted

const PATH := "user://living_world.save"
const AUTOSAVE := "user://living_world.autosave"
const FRONTIER := "user://living_world.campaign.save"
const FRONTIER_AUTOSAVE := "user://living_world.campaign.autosave"
const VERSION := 1
const MAX_BYTES := 16 * 1024 * 1024

static func read_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 40 or file.get_length() > MAX_BYTES:
		return {}
	if file.get_buffer(4).get_string_from_ascii() != "LWLD" or file.get_32() != VERSION:
		return {}
	var digest := file.get_buffer(32)
	var payload := file.get_buffer(file.get_length() - file.get_position())
	if checksum(payload) != digest:
		return {}
	var decoded = bytes_to_var(payload)
	return decoded if decoded is Dictionary else {}

static func checksum(payload: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(payload)
	return context.finish()

static func write(snapshot: Dictionary, path: String = PATH) -> Error:
	var payload := var_to_bytes(snapshot)
	if payload.size() + 40 > MAX_BYTES:
		return ERR_OUT_OF_MEMORY
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer("LWLD".to_ascii_buffer())
	file.store_32(VERSION)
	file.store_buffer(checksum(payload))
	file.store_buffer(payload)
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		return result
	# P0: o .bak é SEMPRE feito a partir do arquivo que já existe —
	# mesmo que ele esteja corrompido e read_file() não consiga lê-lo.
	# Antes, um save corrompido não gerava .bak e se perdia de vez.
	if FileAccess.file_exists(path):
		result = DirAccess.copy_absolute(path, path + ".bak")
		if result != OK:
			return result
	# Rename only after the replacement and the previous save are on disk.
	return DirAccess.rename_absolute(temporary, path)
