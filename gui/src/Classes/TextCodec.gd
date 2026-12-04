## The game's scripts are Windows-1252 text (that is what the decompiler writes and the compiler reads).
class_name TextCodec
extends RefCounted

# Unicode code points for bytes 0x80-0x9F in Windows-1252 (0 = unused byte).
const CP1252_HIGH := [
	0x20AC, 0, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, 0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0, 0x017D, 0,
	0, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, 0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0, 0x017E, 0x0178,
]


static func decode_1252(bytes: PackedByteArray) -> String:
	var ascii := true
	for b in bytes:
		if b > 127:
			ascii = false
			break
	if ascii:
		return bytes.get_string_from_ascii()
	var codes := PackedInt32Array()
	codes.resize(bytes.size())
	for i in bytes.size():
		var b := bytes[i]
		if b >= 0x80 and b <= 0x9F and CP1252_HIGH[b - 0x80] != 0:
			codes[i] = CP1252_HIGH[b - 0x80]
		else:
			codes[i] = b
	return codes.to_byte_array().get_string_from_utf32()


static func encode_1252(text: String) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(text.length())
	for i in text.length():
		var c := text.unicode_at(i)
		if c < 0x80 or (c >= 0xA0 and c <= 0xFF):
			out[i] = c
		else:
			var idx := CP1252_HIGH.find(c)
			out[i] = 0x80 + idx if idx >= 0 else 0x3F  # '?'
	return out


static func read_file(path: String) -> String:
	return decode_1252(FileAccess.get_file_as_bytes(path))


static func write_file(path: String, text: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_buffer(encode_1252(text))
	f.close()
	return OK
