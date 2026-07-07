package main

import "core:fmt"

import "ui"

main :: proc() {
	tree := ui.init(20)
	node, failure := ui.add_node(&tree, ui.ROOT)
	node, failure = ui.add_node(&tree, node)
	node, failure = ui.add_node(&tree, ui.get_parent(&tree, node))
	node, failure = ui.add_node(&tree, node)
	node, failure = ui.add_node(&tree, ui.ROOT)

	ui.debug_print_tree(&tree)
}

