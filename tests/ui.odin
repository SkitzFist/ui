package tests

import "core:fmt"
import "core:math/rand"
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
			testing.expect(
				t,
				root_children[0] == ui.get_index(child),
				"node and parents child should equal",
			)
			testing.expect(
				t,
				child_count == 1,
				"If only one child exists...child count should be 1",
			)
			testing.expect(
				t,
				tree.child_map[0][0] == ui.get_index(child) && len(tree.child_map[0]) == 1,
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
get_subtree_node_count_only_root_as_parent :: proc(t: ^testing.T) {
	test_base(
		t,
		proc(t: ^testing.T, tree: ^ui.Tree) {
			// setup
			node_count := 20
			build_wide_tree(tree, node_count - 1)

			// test
			count := ui.get_subtree_node_count(tree, ui.ROOT)

			// expectations
			testing.expect(
				t,
				count == node_count,
				fmt.bprintf(str_buf[:], "Expected count=%v, not: %v", node_count, count),
			)

		},
	)
}

@(test)
get_subtree_node_count_deep_tree :: proc(t: ^testing.T) {
	test_base(
		t,
		proc(t: ^testing.T, tree: ^ui.Tree) {
			// setup
			node_count := 20

			build_deep_tree(tree, node_count - 1)

			// test
			count := ui.get_subtree_node_count(tree, ui.ROOT)

			// expectations
			testing.expect(
				t,
				count == node_count,
				fmt.bprintf(str_buf[:], "Expected count=%v, not: %v", node_count, count),
			)
		},
	)
}

@(test)
get_subtree_node_count_random :: proc(t: ^testing.T) {
	test_base(
		t,
		proc(t: ^testing.T, tree: ^ui.Tree) {
			// setup
			node_count := 20

			build_random_tree(tree, node_count - 1)

			// test
			count := ui.get_subtree_node_count(tree, ui.ROOT)

			// expectations
			testing.expect(
				t,
				count == node_count,
				fmt.bprintf(str_buf[:], "Expected count=%v, not: %v", node_count, count),
			)
		},
	)
}

@(test)
get_subtree_indexes :: proc(t: ^testing.T) {
	test_base(
		t,
		proc(t: ^testing.T, tree: ^ui.Tree) {
			// setup
			node_count := 20
			build_deep_tree(tree, node_count - 1)
			list := make([dynamic]ui.Index, 0, node_count, context.temp_allocator)

			// test
			ui.get_subtree_node_indexes(tree, ui.ROOT, &list)

			// expectations
			testing.expect(t, len(tree.nodes) == len(list), "Expected to catch all indexes")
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

@(test)
subtree_is_removed :: proc(t: ^testing.T) {
	test_base(
		t,
		proc(t: ^testing.T, tree: ^ui.Tree) {
			// setup
			ROOT_CHILDREN_COUNT :: 2
			SUBTREE_LENGTH :: 4
			for i in 0 ..< ROOT_CHILDREN_COUNT {
				build_deep_tree(tree, SUBTREE_LENGTH)
			}

			//remove first child of root
			node_to_remove := tree.nodes[1]

			// test
			removed, failure := ui.remove_node(tree, node_to_remove)

			// expectations
			total_node_count := ui.get_subtree_node_count(tree, ui.ROOT)
			expected_node_count := SUBTREE_LENGTH + 1
			testing.expect(t, failure == .NONE, "No failure should happen")
			testing.expect(
				t,
				total_node_count == expected_node_count,
				get_error_string(
					tree,
					fmt.bprintf(
						str_buf[:],
						"Expecting total node count to be: %v not %v",
						expected_node_count,
						total_node_count,
					),
				),
			)

			testing.expect(
				t,
				len(tree.removed) == SUBTREE_LENGTH,
				fmt.bprintf(
					str_buf[:],
					"Expected remove count to be %v not %v",
					SUBTREE_LENGTH,
					len(tree.removed),
				),
			)

		},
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

build_wide_tree :: proc(tree: ^ui.Tree, child_count: int, start: ui.Node = ui.ROOT) {
	for i in 0 ..< child_count {
		ui.add_node(tree, start)
	}
}

build_deep_tree :: proc(tree: ^ui.Tree, child_count: int, start: ui.Node = ui.ROOT) {
	prev := start

	for i in 0 ..< child_count {
		prev, _ = ui.add_node(tree, prev)
	}
}

build_random_tree :: proc(tree: ^ui.Tree, child_count: int) {
	for i in 0 ..< child_count {
		random_node := tree.nodes[rand.int_range(0, len(tree.nodes))]
		ui.add_node(tree, random_node)
	}
}

// copy below for quick impl
// @(test)
// test :: proc(t: ^testing.T) {
// 	test_base(
// 		t,
// 		proc(t: ^testing.T, tree: ^ui.Tree) {
// 			// setup

// 			// test

// 			// expectations

// 		},
// 	)
// }

