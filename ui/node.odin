package ui

// TODO handle shoulde include generation

/*
	31      15             0
	| index | parent_index |
*/
Node :: u32
ROOT: Node : 0

@(private = "file")
BITS: Node : 16

@(private = "file")
MASK: Node : (1 << BITS) - 1

@(private = "file")
INDEX_SHIFT: Node : 16

@(private = "file")
PARENT_SHIFT: Node : 0

@(private)
set_bits :: #force_inline proc(node: Node, shift: Node, data: u16) -> Node {
	node := node

	node &= ~(MASK << shift)
	node |= (Node(data) & MASK) << shift

	return node
}

@(private)
get_index :: #force_inline proc(node: Node) -> u16 {
	return u16((node >> INDEX_SHIFT) & MASK)
}

@(private)
get_parent_index :: #force_inline proc(node: Node) -> u16 {
	return u16((node >> PARENT_SHIFT) & MASK)
}

create_node :: #force_inline proc(index, parent_index: u16) -> Node {
	node := set_bits({}, INDEX_SHIFT, index)
	return set_bits(node, PARENT_SHIFT, parent_index)
}

