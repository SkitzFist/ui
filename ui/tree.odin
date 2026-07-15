package ui

import "core:container/intrusive/list"
import "core:fmt"
import "core:mem"

Ui_Failure :: enum {
	NONE,
	PARENT_DOES_NOT_EXIST,
	PARENT_CHILD_LIST_WAS_NOT_FOUND,
	NODE_DOES_NOT_EXIST,
	CANT_REMOVE_ROOT,
	NODE_REMOVED,
}

Index :: u16

Tree :: struct {
	nodes:     [dynamic]Node,
	child_map: map[Index][dynamic]Index,
	removed:   [dynamic]Index,
}

init :: proc(cap: int) -> Tree {
	tree := Tree {
		nodes     = make([dynamic]Node, 0, cap),
		child_map = make(map[Index][dynamic]Index), // in final version, should be array instead of map
		removed   = make([dynamic]Index, 0, 10),
	}

	// add root node
	append(&tree.nodes, create_node(0, 0))

	return tree
}

destroy :: proc(tree: ^Tree) {
	delete(tree.nodes)
	delete(tree.removed)

	for key, item in tree.child_map {
		delete(item)
	}
	delete(tree.child_map)
}

// Adds node to ui. Will return NONE and a failure reason when failing.
add_node :: proc(tree: ^Tree, parent: Node) -> (Node, Ui_Failure) {
	if !node_exists(tree, parent) {
		return NONE, Ui_Failure.PARENT_DOES_NOT_EXIST
	}
	parent_index := get_index(parent)

	node_index: Index
	node: Node
	if len(tree.removed) > 0 {
		node_index = pop(&tree.removed)
		node = set_removed(tree.nodes[node_index], false)
		node = increment_generation(node)
		tree.nodes[node_index] = node
	} else {
		node_index = Index(len(tree.nodes))
		node = create_node(node_index, parent_index)
		append(&tree.nodes, node)
	}

	if parent_index not_in tree.child_map {
		tree.child_map[parent_index] = make([dynamic]Index, 0, 2)
	}
	append(&tree.child_map[parent_index], node_index)

	return node, .NONE
}

// removes a node and all it's children and grandchildren (effectively removing a subtree)
remove_node :: proc(tree: ^Tree, node: Node) -> (removed_node: Node, failure: Ui_Failure) {
	if node == ROOT {
		return NONE, .CANT_REMOVE_ROOT
	}

	if get_removed(node) {
		return NONE, .NODE_REMOVED
	}

	if !node_exists(tree, node) {
		return NONE, .NODE_DOES_NOT_EXIST
	}

	sub_tree_count := get_subtree_node_count(tree, node)
	list := make([dynamic]Index, 0, sub_tree_count, context.temp_allocator)
	get_subtree_node_indexes(tree, node, &list)

	// 1. remove childrens map
	for node_index in list {
		if node_index not_in tree.child_map {continue}
		delete(tree.child_map[node_index])
		delete_key(&tree.child_map, node_index)
	}

	// 2. remove node from parent child map
	node_index := get_index(node)
	parent_index := get_parent_index(node)
	parents_children, ok := &tree.child_map[parent_index]

	if !ok {
		return NONE, .PARENT_CHILD_LIST_WAS_NOT_FOUND
	}

	for child, i in parents_children {
		if child == node_index {
			unordered_remove(parents_children, i)
			break
		}
	}

	// 3. set removed true in tree.nodes[]
	for node_index in list {
		tree.nodes[node_index] = set_removed(tree.nodes[node_index], true)
	}

	// 4. append recyclable indexes
	for node_index in list {
		append(&tree.removed, node_index)
	}

	return tree.nodes[node_index], .NONE
}

// --- fetching data --- //


// On Success: returns parent node.
// On Failure: returns NONE ( u32(0) )
get_parent :: proc(tree: ^Tree, node: Node) -> Node {
	parent_index := get_parent_index(node)
	if !node_index_exists(tree, parent_index) {
		return NONE
	}
	return tree.nodes[parent_index]
}

// Returns a slice of childrens indexes.
@(private = "file")
get_children_by_index :: #force_inline proc(tree: ^Tree, index: Index) -> []Index {
	if index not_in tree.child_map {
		return {}
	}

	return tree.child_map[index][:]
}

// Returns a slice of childrens indexes.
@(private = "file")
get_children_by_node :: #force_inline proc(tree: ^Tree, node: Node) -> []Index {
	return get_children_by_index(tree, get_index(node))
}

// Returns a slice of childrens indexes.
get_children :: proc {
	get_children_by_index,
	get_children_by_node,
}

// Returns the node count of subtree
get_subtree_node_count :: proc(tree: ^Tree, node: Node) -> int {
	node_index := get_index(node)
	child_count: int

	if node_index not_in tree.child_map {
		return 1
	}

	for child_index in tree.child_map[node_index] {
		child_count += get_subtree_node_count(tree, tree.nodes[child_index])
	}

	return child_count + 1
}

// Returns collected node indexes of subtree
get_subtree_node_indexes :: proc(tree: ^Tree, node: Node, list: ^[dynamic]Index) {
	append(list, get_index(node))
	get_subtree_node_indexes_internal(tree, node, list)
}

@(private = "file")
get_subtree_node_indexes_internal :: proc(tree: ^Tree, node: Node, list: ^[dynamic]Index) {
	node_index := get_index(node)

	if node_index not_in tree.child_map {
		return
	}

	for child_index in tree.child_map[node_index] {
		append(list, child_index)
	}

	for child_index in tree.child_map[node_index] {
		get_subtree_node_indexes_internal(tree, tree.nodes[child_index], list)
	}
}

get_sorted :: proc(
	tree: ^Tree,
	start_node: Node = ROOT,
	allocator: mem.Allocator = context.temp_allocator,
) -> [dynamic]Node {
	count := get_subtree_node_count(tree, start_node)
	indexes := make([dynamic]Index, 0, count, context.temp_allocator)
	get_subtree_node_indexes(tree, start_node, &indexes)

	fmt.println("\nIndexes:", indexes)

	return {}
}

// ---- checks --- //


// checks if index is within tree.nodes length
node_index_exists :: proc(tree: ^Tree, index: Index) -> bool {
	return int(index) < len(tree.nodes)
}

// checks if node exists
node_exists :: #force_inline proc(tree: ^Tree, node: Node) -> bool {
	index := get_index(node)
	return int(index) < len(tree.nodes) && tree.nodes[index] == node && !get_removed(node)
}

// ---- DEBUG ---- //
debug_print_tree :: proc(tree: ^Tree) {
	debug_print_tree_node(tree, ROOT, 0, false)
}

debug_print_tree_node :: proc(tree: ^Tree, node: Node, depth: int, is_last_child: bool) {

	if (depth != 1) {
		fmt.print("|")
	}

	if depth != 0 {
		for i in 0 ..< depth - 1 {
			fmt.print("   ", sep = "")
		}

		if is_last_child {
			fmt.print("└--")
		} else {
			fmt.print("├--")
		}

	}

	index := get_index(node)
	parent := get_parent(tree, node)
	parent_index := get_index(parent)

	fmt.printfln(
		"Node %v (index: %v, parent: %v, parent_index: %v)",
		node,
		index,
		parent,
		parent_index,
	)

	children, error := tree.child_map[index]

	for child_index, i in children {
		debug_print_tree_node(tree, tree.nodes[child_index], depth + 1, i == len(children) - 1)
	}
}

