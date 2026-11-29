class_name DecisionTree
extends RefCounted

class DTNode:
	var condition: Callable
	var action: Callable
	var yes_node: DTNode = null # Subárbol izquierdo (True)
	var no_node: DTNode = null  # Subárbol derecho (False)
	var is_leaf: bool = false

	# Constructor para nodo de decisión (interno)
	static func make_decision(_condition: Callable, _yes: DTNode, _no: DTNode) -> DTNode:
		var node = DTNode.new()
		node.condition = _condition
		node.yes_node = _yes
		node.no_node = _no
		node.is_leaf = false
		return node

	# Constructor para nodo hoja (acción final)
	static func make_action(_action: Callable) -> DTNode:
		var node = DTNode.new()
		node.action = _action
		node.is_leaf = true
		return node

	# Recorrido de raíz a hoja en O(h)
	func evaluate() -> void:
		if is_leaf:
			if action.is_valid():
				action.call()
			return
		
		if condition.call():
			if yes_node != null:
				yes_node.evaluate()
		else:
			if no_node != null:
				no_node.evaluate()
