extends RefCounted
## Generatore di codici QR (modalità byte, correzione M o L), per il collegamento dei telefoni.
## Basato sull'algoritmo standard ISO 18004 (stessa struttura della libreria di riferimento di Nayuki).

const ECC_CW := {
	"L": [-1, 7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
	"M": [-1, 10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28],
}
const BLOCKS := {
	"L": [-1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8, 8, 9, 9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25],
	"M": [-1, 1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49],
}
const FMT_BITS := {"L": 1, "M": 0}

var size := 0
var mods: Array = []     # [y][x] bool scuro
var fn: Array = []       # [y][x] bool modulo di servizio

## Restituisce una griglia di booleani [y][x] (true = scuro), senza margine.
static func encode(text: String, ecl := "M") -> Array:
	var q = load("res://scripts/qr.gd").new()
	return q._make(text.to_utf8_buffer(), ecl)

static func _raw_modules(ver: int) -> int:
	var r := (16 * ver + 128) * ver + 64
	if ver >= 2:
		var na := ver / 7 + 2
		r -= (25 * na - 10) * na - 55
		if ver >= 7:
			r -= 36
	return r

static func _data_cw(ver: int, ecl: String) -> int:
	return _raw_modules(ver) / 8 - ECC_CW[ecl][ver] * BLOCKS[ecl][ver]

func _make(data: PackedByteArray, ecl: String) -> Array:
	var ver := 1
	while true:
		var cc := 8 if ver <= 9 else 16
		if 4 + cc + data.size() * 8 <= _data_cw(ver, ecl) * 8:
			break
		ver += 1
		if ver > 40:
			return []
	# flusso di bit
	var bits: Array[int] = []
	_append(bits, 4, 4)
	_append(bits, data.size(), 8 if ver <= 9 else 16)
	for b in data:
		_append(bits, b, 8)
	var cap := _data_cw(ver, ecl) * 8
	_append(bits, 0, mini(4, cap - bits.size()))
	_append(bits, 0, (8 - bits.size() % 8) % 8)
	var pad := 0xEC
	while bits.size() < cap:
		_append(bits, pad, 8)
		pad ^= 0xEC ^ 0x11
	var cw := PackedByteArray()
	cw.resize(bits.size() / 8)
	for i in bits.size():
		cw[i >> 3] |= bits[i] << (7 - (i & 7))
	# disegno
	size = ver * 4 + 17
	mods = []
	fn = []
	for y in size:
		var r1 := []
		var r2 := []
		r1.resize(size); r1.fill(false)
		r2.resize(size); r2.fill(false)
		mods.append(r1)
		fn.append(r2)
	_function_patterns(ver, ecl)
	_draw_codewords(_ecc_interleave(cw, ver, ecl))
	# maschera: si sceglie quella con la penalità più bassa
	var best := 0
	var best_p := 1 << 30
	for m in 8:
		_mask(m)
		_format(ecl, m)
		var p := _penalty()
		if p < best_p:
			best_p = p; best = m
		_mask(m)
	_mask(best)
	_format(ecl, best)
	return mods

func _append(bits: Array[int], v: int, n: int) -> void:
	for i in range(n - 1, -1, -1):
		bits.append((v >> i) & 1)

func _set_fn(x: int, y: int, dark: bool) -> void:
	mods[y][x] = dark
	fn[y][x] = true

func _function_patterns(ver: int, ecl: String) -> void:
	for i in size:
		_set_fn(6, i, i % 2 == 0)
		_set_fn(i, 6, i % 2 == 0)
	_finder(3, 3)
	_finder(size - 4, 3)
	_finder(3, size - 4)
	var al := _align_pos(ver)
	var n := al.size()
	for i in n:
		for j in n:
			if (i == 0 and j == 0) or (i == 0 and j == n - 1) or (i == n - 1 and j == 0):
				continue
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					_set_fn(al[i] + dx, al[j] + dy, maxi(absi(dx), absi(dy)) != 1)
	_format(ecl, 0)
	if ver >= 7:
		var rem := ver
		for i in 12:
			rem = (rem << 1) ^ ((rem >> 11) * 0x1F25)
		var b := (ver << 12) | rem
		for i in 18:
			var bit := ((b >> i) & 1) != 0
			var a := size - 11 + i % 3
			var c := i / 3
			_set_fn(a, c, bit)
			_set_fn(c, a, bit)

func _finder(x: int, y: int) -> void:
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var d := maxi(absi(dx), absi(dy))
			var xx := x + dx
			var yy := y + dy
			if xx >= 0 and xx < size and yy >= 0 and yy < size:
				_set_fn(xx, yy, d != 2 and d != 4)

func _align_pos(ver: int) -> Array:
	if ver == 1:
		return []
	var na := ver / 7 + 2
	var step := (ver * 8 + na * 3 + 5) / (na * 4 - 4) * 2
	var r := []
	r.resize(na)
	r[0] = 6
	var pos := size - 7
	for i in range(na - 1, 0, -1):
		r[i] = pos
		pos -= step
	return r

func _format(ecl: String, mask: int) -> void:
	var data: int = (FMT_BITS[ecl] << 3) | mask
	var rem := data
	for i in 10:
		rem = (rem << 1) ^ ((rem >> 9) * 0x537)
	var b := ((data << 10) | rem) ^ 0x5412
	for i in 6:
		_set_fn(8, i, ((b >> i) & 1) != 0)
	_set_fn(8, 7, ((b >> 6) & 1) != 0)
	_set_fn(8, 8, ((b >> 7) & 1) != 0)
	_set_fn(7, 8, ((b >> 8) & 1) != 0)
	for i in range(9, 15):
		_set_fn(14 - i, 8, ((b >> i) & 1) != 0)
	for i in 8:
		_set_fn(size - 1 - i, 8, ((b >> i) & 1) != 0)
	for i in range(8, 15):
		_set_fn(8, size - 15 + i, ((b >> i) & 1) != 0)
	_set_fn(8, size - 8, true)

static func _gf_mul(x: int, y: int) -> int:
	var z := 0
	for i in range(7, -1, -1):
		z = (z << 1) ^ ((z >> 7) * 0x11D)
		z ^= ((y >> i) & 1) * x
	return z & 0xFF

static func _rs_divisor(deg: int) -> Array:
	var r := []
	r.resize(deg); r.fill(0)
	r[deg - 1] = 1
	var root := 1
	for i in deg:
		for j in deg:
			r[j] = _gf_mul(r[j], root)
			if j + 1 < deg:
				r[j] ^= r[j + 1]
		root = _gf_mul(root, 2)
	return r

static func _rs_rem(data: Array, div: Array) -> Array:
	var r := []
	r.resize(div.size()); r.fill(0)
	for b in data:
		var f: int = b ^ r[0]
		r.remove_at(0)
		r.append(0)
		for i in r.size():
			r[i] ^= _gf_mul(div[i], f)
	return r

func _ecc_interleave(data: PackedByteArray, ver: int, ecl: String) -> Array:
	var nb: int = BLOCKS[ecl][ver]
	var el: int = ECC_CW[ecl][ver]
	var raw := _raw_modules(ver) / 8
	var n_short := nb - raw % nb
	var short_len := raw / nb
	var div := _rs_divisor(el)
	var blocks := []
	var k := 0
	for i in nb:
		var ln := short_len - el + (0 if i < n_short else 1)
		var dat := []
		for j in ln:
			dat.append(data[k + j])
		k += ln
		var ecc := _rs_rem(dat, div)
		if i < n_short:
			dat.append(0)
		dat.append_array(ecc)
		blocks.append(dat)
	var out := []
	for i in blocks[0].size():
		for j in blocks.size():
			if i != short_len - el or j >= n_short:
				out.append(blocks[j][i])
	return out

func _draw_codewords(data: Array) -> void:
	var i := 0
	var right := size - 1
	while right >= 1:
		if right == 6:
			right = 5
		for vert in size:
			for j in 2:
				var x := right - j
				var up := ((right + 1) & 2) == 0
				var y := size - 1 - vert if up else vert
				if not fn[y][x] and i < data.size() * 8:
					mods[y][x] = ((data[i >> 3] >> (7 - (i & 7))) & 1) != 0
					i += 1
		right -= 2

func _mask(m: int) -> void:
	for y in size:
		for x in size:
			if fn[y][x]:
				continue
			var inv := false
			match m:
				0: inv = (x + y) % 2 == 0
				1: inv = y % 2 == 0
				2: inv = x % 3 == 0
				3: inv = (x + y) % 3 == 0
				4: inv = (x / 3 + y / 2) % 2 == 0
				5: inv = x * y % 2 + x * y % 3 == 0
				6: inv = (x * y % 2 + x * y % 3) % 2 == 0
				7: inv = ((x + y) % 2 + x * y % 3) % 2 == 0
			if inv:
				mods[y][x] = not mods[y][x]

## Penalità semplificata (righe/colonne uniformi, blocchi 2x2, equilibrio chiaro/scuro).
func _penalty() -> int:
	var p := 0
	for pass_i in 2:
		for a in size:
			var run := 1
			for b in range(1, size):
				var c1: bool = mods[a][b] if pass_i == 0 else mods[b][a]
				var c0: bool = mods[a][b - 1] if pass_i == 0 else mods[b - 1][a]
				if c1 == c0:
					run += 1
					if run == 5: p += 3
					elif run > 5: p += 1
				else:
					run = 1
	var dark := 0
	for y in size:
		for x in size:
			if mods[y][x]: dark += 1
			if x < size - 1 and y < size - 1:
				var c: bool = mods[y][x]
				if c == mods[y][x + 1] and c == mods[y + 1][x] and c == mods[y + 1][x + 1]:
					p += 3
	var total := size * size
	p += absi(dark * 20 - total * 10) / total * 10
	return p
