package ui

Bit_Field :: struct {
	bits:  u32,
	shift: u32,
}

field_mask :: #force_inline proc($T: typeid, field: Bit_Field) -> T {
	return T((u64(1) << field.bits) - 1)
}

set_field :: #force_inline proc(handle: $T, field: Bit_Field, value: $V) -> T {
	mask := field_mask(T, field)

	handle := handle

	handle &= ~(mask << T(field.shift))
	handle |= (T(value) & mask) << T(field.shift)

	return handle
}

get_field :: #force_inline proc(handle: $T, field: Bit_Field, $V: typeid) -> V {
	mask := field_mask(T, field)

	return V((handle >> T(field.shift)) & mask)
}

