package ui

/*
	has 24 bits that can be used to set flags
*/
Node :: u64
ROOT: Node : 4294967296
NONE: Node : 0

@(private = "file")
INDEX: Bit_Field : {bits = 16, shift = 0}

@(private = "file")
PARENT_INDEX: Bit_Field : {bits = 16, shift = INDEX.shift + INDEX.bits}

@(private = "file")
GENERATION: Bit_Field : {bits = 8, shift = PARENT_INDEX.shift + PARENT_INDEX.bits}

@(private = "file")
REMOVED: Bit_Field : {bits = 1, shift = GENERATION.shift + GENERATION.bits}

@(private = "file")
TOTAL_BITS :: INDEX.bits + PARENT_INDEX.bits + GENERATION.bits + REMOVED.bits
#assert(TOTAL_BITS <= 64)

@(private)
get_index :: #force_inline proc(node: Node) -> u16 {
	return get_field(node, INDEX, u16)
}

@(private)
get_parent_index :: #force_inline proc(node: Node) -> u16 {
	return get_field(node, PARENT_INDEX, u16)
}

@(private)
get_generation :: #force_inline proc(node: Node) -> u8 {
	return get_field(node, GENERATION, u8)
}

@(private)
increment_generation :: #force_inline proc(node: Node) -> Node {
	current := get_generation(node)
	new := (current + 1) % 255
	return set_field(node, GENERATION, new)
}

get_removed :: proc(node: Node) -> bool {
	return get_field(node, REMOVED, bool)
}

set_removed :: proc(node: Node, removed: bool) -> Node {
	return set_field(node, REMOVED, removed)
}

create_node :: #force_inline proc(index, parent_index: u16) -> Node {
	node := set_field(Node{}, INDEX, index)
	node = set_field(node, PARENT_INDEX, parent_index)
	node = set_field(node, GENERATION, 1)
	node = set_field(node, REMOVED, false)

	return node
}

