class_name SupportJob
extends RefCounted
## One support calculation that runs in another thread on a copy of the graph.

## Who waits for an answer gets it at the so manyth look and not before, however quick or slow the
## computer is. A phone needs about four for a big house.
static var looks := 1

## What is being calculated: a Structure or a Debris.
var about: RefCounted
## The copy; its islands and overloaded hold the answer once take() returned true.
var graph: SupportGraph

## When it was asked, by the clock of the site.
var asked_at := 0.0

var _task := -1
var _looked := 0


func busy() -> bool:
	return _task >= 0


func begin(subject: RefCounted, copy: SupportGraph, work: Callable, now: float) -> void:
	about = subject
	graph = copy
	asked_at = now
	_looked = 0
	# Before the shaders the engine makes in the same threads, or a house hangs in the air for them.
	_task = WorkerThreadPool.add_task(work, true, "support")


## True once, when the answer is there. `patient` waits for it.
func take(patient: bool) -> bool:
	_looked += 1
	if _task < 0 or (patient and _looked < looks):
		return false
	if not patient and not WorkerThreadPool.is_task_completed(_task):
		return false
	drop()
	return true


## Forgets the question; the thread is waited for, since it still reads the copy.
func drop() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
