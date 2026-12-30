extends RefCounted
## Runs many jobs on every core. GDScript prepares some operations the first time that they
## run: threads that get there together crash Godot 4.8 (signal 11). The jobs
## in `alone`, which should reach as much code as they can, therefore run first, one at a time.


static func run(work: Callable, count: int, alone: Array[int] = [0]) -> void:
	for index: int in alone:
		work.call(index)
	var rest: Array = range(count).filter(func(index: int) -> bool: return not alone.has(index))
	if rest.is_empty():
		return
	WorkerThreadPool.wait_for_group_task_completion(
			WorkerThreadPool.add_group_task(func(i: int) -> void: work.call(rest[i]), rest.size()))
