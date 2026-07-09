package tests

import "core:fmt"
import "core:mem"
import "core:testing"

import "../ui"

@(test)
root_exists_on_init :: proc(t: ^testing.T) {
	tree := ui.init(5)
	defer ui.destroy(&tree)

	testing.expect(t, tree.nodes[0] == ui.ROOT, "Root should be created at init")
}

@(test)
parent_of_root_is_root :: proc(t: ^testing.T) {
	tree := ui.init(5)
	defer ui.destroy(&tree)

	parent := ui.get_parent(&tree, ui.ROOT)

	testing.expect(t, parent == ui.ROOT, "Root should have itself as parent")
}

@(test)
can_add_single_child_to_root :: proc(t: ^testing.T) {
	test_base(
		t,
		proc(t: ^testing.T, tree: ^ui.Tree) {
			// setup
			expected_child_count := 1

			// test
			child, failure := ui.add_node(tree, ui.ROOT)
			root_children := ui.get_children(tree, ui.ROOT)
			child_count := len(root_children)

			// expectations
			testing.expect(t, failure == .NONE, "No failure expected")
			testing.expect(t, tree.nodes[1] == child, "Child does not equal inserted child")
			testing.expect(t, root_children[0] == child, "node and parents child should equal")
			testing.expect(
				t,
				child_count == 1,
				"If only one child exists...child count should be 1",
			)
			testing.expect(
				t,
				tree.child_map[0][0] == child && len(tree.child_map[0]) == 1,
				"Directly accessing child map should yield same results as above",
			)
		},
	)
}

@(test)
can_add_multiple_children_to_root :: proc(t: ^testing.T) {
	test_base(
		t,
		proc(t: ^testing.T, tree: ^ui.Tree) {
			//setup
			child_count :: 5
			children: [child_count]ui.Node

			//test
			for i in 0 ..< child_count {
				node := ui.add_node(tree, ui.ROOT) or_continue
				children[i] = node
			}
			root_children := ui.get_children(tree, ui.ROOT)

			//expectations
			testing.expect(t, len(tree.child_map[0]) == child_count, "len should be equal")
			testing.expect(t, len(root_children) == child_count, "len should be equal")

			for i in 0 ..< child_count {
				testing.expect(t, tree.nodes[i + 1] == children[i])
				testing.expect(t, root_children[i] == children[i])
			}
		},
	)
}

@(test)
node_exists :: proc(t: ^testing.T) {
	test_base(
		t,
		proc(t: ^testing.T, tree: ^ui.Tree) {
			// setup
			existant_node, failure := ui.add_node(tree, ui.ROOT)
			non_existant_node: ui.Node = ui.create_node(255, 100)

			// test
			root_should_exist := ui.node_exists(tree, ui.ROOT)
			should_exist := ui.node_exists(tree, existant_node)
			should_not_exist := ui.node_exists(tree, non_existant_node)

			// expectations
			testing.expect(t, root_should_exist, "Root should exist")
			testing.expect(t, should_exist, "Node should exist")
			testing.expect(
				t,
				should_not_exist == false,
				get_error_string(tree, "Non_existant should not exist"),
			)
		},
	)
}

@(test)
removed_node_is_not_equal :: proc(t: ^testing.T) {
	node := ui.create_node(0, 0)
	removed := ui.set_removed(node, true)

	testing.expect(
		t,
		node != removed,
		"A node with removed bit set, should never equal one with the removed field unset",
	)
}

// ---- UTIL ---- //
test_base :: proc(t: ^testing.T, body: proc(t: ^testing.T, tree: ^ui.Tree)) {
	tmp_buf: [1024]byte
	arena: mem.Arena
	mem.arena_init(&arena, tmp_buf[:])
	context.temp_allocator = mem.arena_allocator(&arena)
	defer mem.arena_free_all(&arena)

	tree := ui.init(5)
	defer ui.destroy(&tree)
	body(t, &tree)
}

str_buf: [1024]byte
get_error_string :: proc(tree: ^ui.Tree, msg: string) -> string {
	return fmt.bprint(str_buf[:], msg, "\nTree:\n", tree)
}

// copy below for quick impl
// @(test)
// test :: proc(t: ^testing.T) {
// 	test_base(
// 		t,
// 		proc(t: ^testing.T, tree: ^ui.Ui) {
// 			// setup

// 			// test

// 			// expectations

// 		},
// 	)
// }

