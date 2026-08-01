package ui

import "skz:util"

/*
	Tree node handle.
	Fields: @Node_Field 
	has 24 unused bits that can be used to set flags
*/
Node :: u64
ROOT: Node : 4294967296
NONE: Node : 0

// Tree node handle bit fields
Node_Field :: enum {
	INDEX,
	PARENT_INDEX,
	GENERATION,
	REMOVED,
}

@(private = "file")
node_fields := util.create_handle_fields(
	Node,
	[Node_Field]Node{.INDEX = 16, .PARENT_INDEX = 16, .GENERATION = 8, .REMOVED = 1},
)

get_index :: #force_inline proc(node: Node) -> u16 {
	return util.get_field(node, node_fields[.INDEX], u16)
}

get_parent_index :: #force_inline proc(node: Node) -> u16 {
	return util.get_field(node, node_fields[.PARENT_INDEX], u16)
}

get_generation :: #force_inline proc(node: Node) -> u8 {
	return util.get_field(node, node_fields[.GENERATION], u8)
}

increment_generation :: #force_inline proc(node: Node) -> Node {
	return util.increment_field(node, node_fields[.GENERATION], u8)
}

get_removed :: proc(node: Node) -> bool {
	return util.get_field(node, node_fields[.REMOVED], bool)
}

set_removed :: proc(node: Node, removed: bool) -> Node {
	return util.set_field(node, node_fields[.REMOVED], removed)
}

create_node :: #force_inline proc(index, parent_index: u16) -> Node {
	node := util.set_field(Node{}, node_fields[.INDEX], index)
	node = util.set_field(node, node_fields[.PARENT_INDEX], parent_index)
	node = util.set_field(node, node_fields[.GENERATION], 1)
	node = util.set_field(node, node_fields[.REMOVED], false)

	return node
}
