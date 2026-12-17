class_name Background
## Slow work (cooking voices and radio segments) off the main thread.
## The answer comes back on the main thread, and only if whoever asked
## is still around. Nothing is left running when the game closes: a
## worker still inside a script while the engine is being taken apart
## is a crash.

static var _running: Dictionary = {}   # ticket -> worker task id
static var _ticket := 0
static var _closing := false

## `work` runs on a worker and must not touch `owner`; its result is
## handed to `done`, a method of `owner`.
static func run(owner: Object, work: Callable, done: Callable) -> void:
	if _closing:
		return
	_ticket += 1
	var ticket := _ticket
	var who := owner.get_instance_id()
	_running[ticket] = WorkerThreadPool.add_task(func() -> void:
		var result = work.call()
		Background._finish.call_deferred(ticket, who, done, result))

static func _finish(ticket: int, who: int, done: Callable, result: Variant) -> void:
	if _running.has(ticket):
		WorkerThreadPool.wait_for_task_completion(_running[ticket])
		_running.erase(ticket)
	if not _closing and is_instance_id_valid(who):
		done.call(result)

## The game is closing: let what is mid-flight land, start nothing new.
static func close() -> void:
	_closing = true
	for ticket in _running:
		WorkerThreadPool.wait_for_task_completion(_running[ticket])
	_running.clear()
