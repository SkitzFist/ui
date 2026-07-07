package ui

import "core:fmt"

Ui_Failure :: enum {
	NONE,
	PARENT_DOES_NOT_EXIST,
	NODE_DOES_NOT_EXIST,
}

Tree :: struct {
	nodes:     [dynamic]Node,
	child_map: map[u16][dynamic]Node,
	removed:   [dynamic]u16,
}

init :: proc(cap: int) -> Tree {
	return {
		nodes = make([dynamic]Node, 1, cap),
		child_map = make(map[u16][dynamic]Node),
		removed = make([dynamic]u16, 0, 10),
	}
}

destroy :: proc(tree: ^Tree) {
	delete(tree.nodes)
	delete(tree.removed)

	for key, item in tree.child_map {
		delete(item)
	}
	delete(tree.child_map)
}

// Adds node to ui. Will return root and a failure reason when failing.
add_node :: proc(tree: ^Tree, parent: Node) -> (Node, Ui_Failure) {
	parent_index := get_index(parent)
	if !node_exists(tree, parent_index) {
		return 0, Ui_Failure.PARENT_DOES_NOT_EXIST
	}

	node_index := u16(len(tree.nodes))
	node := create_node(node_index, parent_index)

	append(&tree.nodes, node)


	if parent_index not_in tree.child_map {
		tree.child_map[parent_index] = make([dynamic]Node, 0, 2)
	}
	append(&tree.child_map[parent_index], node)

	return node, .NONE
}

// --- fetching data --- //

// returns parent. If parent don't exist, return root and failure reason
get_parent_error :: proc(tree: ^Tree, node: Node) -> (Node, Ui_Failure) {
	parent_index := get_parent_index(node)

	if !node_exists(tree, parent_index) {
		return 0, Ui_Failure.PARENT_DOES_NOT_EXIST
	}

	return tree.nodes[parent_index], .NONE
}

// Returns parent. Has no safeguards, if you want safeguard and error propegation use get_parent_error
get_parent :: proc(tree: ^Tree, node: Node) -> Node {
	parent_index := get_parent_index(node)
	return tree.nodes[parent_index]
}

// TODO user should be able to add allocator as parameter which should default to contex.temp
@(private = "file")
get_children_by_index :: #force_inline proc(tree: ^Tree, index: u16) -> []Node {
	if index not_in tree.child_map {
		return {}
	}

	return tree.child_map[index][:]
}

// TODO user should be able to add allocator as parameter which should default to contex.temp
@(private = "file")
get_children_by_node :: #force_inline proc(tree: ^Tree, node: Node) -> []Node {
	return get_children_by_index(tree, get_index(node))
}

// returns slice of child Node:s, empty array when no children exists
// slice is allocated with context.temp_allocator
get_children :: proc {
	get_children_by_index,
	get_children_by_node,
}

// ---- checks --- //

// checks if node exists
@(private = "file")
node_exists_by_index :: #force_inline proc(tree: ^Tree, node_index: u16) -> bool {
	return int(node_index) < len(tree.nodes) && !is_removed(tree, node_index)
}

// checks if node exists
@(private = "file")
node_exists_by_node :: #force_inline proc(tree: ^Tree, node: Node) -> bool {
	return node_exists_by_index(tree, get_index(node))
}

// checks if node exists
node_exists :: proc {
	node_exists_by_index,
	node_exists_by_node,
}

// checks if node was recently removed. Should be cleared every frame, in order to keep searches short.
is_removed :: proc(tree: ^Tree, node_index: u16) -> bool {
	for index in tree.removed {
		if index == node_index {
			return true
		}
	}

	return false
}

// ---- DEBUG ---- //
debug_print_tree :: proc(tree: ^Tree) {
	debug_print_tree_node(tree, ROOT, 0)
}

debug_print_tree_node :: proc(tree: ^Tree, node: Node, depth: int) {
	for i in 0 ..< depth {
		fmt.print("*", sep = "")
	}

	index := get_index(node)
	parent, failure := get_parent_error(tree, node)
	parent_index := get_index(parent)

	fmt.printfln(
		" Node %v (index: %v, parent: %v, parent_index: %v)",
		node,
		index,
		parent,
		parent_index,
	)

	children, error := tree.child_map[index]

	for child in children {
		debug_print_tree_node(tree, child, depth + 1)
	}
}

