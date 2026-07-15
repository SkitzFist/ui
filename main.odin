package main

import "core:fmt"
import "core:math/rand"

import "ui"

main :: proc() {
	tree := ui.init(20)

	build_wide_tree(&tree, 3)

	build_deep_tree(&tree, 3, tree.nodes[1])

	build_wide_tree(&tree, 2, tree.nodes[2])

	build_deep_tree(&tree, 5)

	ui.debug_print_tree(&tree)

	ui.get_sorted(&tree)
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

