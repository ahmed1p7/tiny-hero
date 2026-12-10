class_name Pools
extends RefCounted
## Generic object pooling for projectiles, pickups, particles and damage numbers.

static var _pools: Dictionary = {}

static func acquire(key: String, parent: Node, factory: Callable) -> Node:
	var arr: Array = _pools.get(key, [])
	var node: Node = null
	if arr.size() > 0:
		node = arr.pop_back()
		_pools[key] = arr
	if node == null:
		node = factory.call()
		if node.get_parent() == null:
			parent.add_child(node)
	return node

static func release(key: String, node: Node) -> void:
	if node == null:
		return
	node.set_process(false)
	node.set_physics_process(false)
	if node is CanvasItem:
		node.visible = false
	if node is CollisionObject2D:
		if node is Area2D:
			node.set_deferred("monitoring", false)
		node.set_deferred("monitorable", false)
	if node is Node2D:
		node.position = Vector2(-9999, -9999)
	var arr: Array = _pools.get(key, [])
	if not arr.has(node):
		arr.push_back(node)
	_pools[key] = arr

static func activate(node: Node) -> void:
	node.set_process(true)
	node.set_physics_process(true)
	if node is CanvasItem:
		node.visible = true
	if node is CollisionObject2D:
		if node is Area2D:
			node.set_deferred("monitoring", true)
		node.set_deferred("monitorable", true)

static func clear() -> void:
	_pools.clear()
