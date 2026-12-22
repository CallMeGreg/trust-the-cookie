class_name Replay
## Applies a recorded command. A seed plus its commands always rebuilds the same run.

static func apply(run: RunController, command: Array) -> bool:
	var a: int = command[1] if command.size() > 1 else -1
	var b: int = command[2] if command.size() > 2 else -1
	var c: int = command[3] if command.size() > 3 else -1
	match command[0]:
		"sit": return run.sit_down()
		"swap": return run.swap_box(a)
		"crack": return run.crack(a)
		"keep": return run.keep(a)
		"leave": return run.leave()
		"send": return run.send_back()
		"charm": return run.use_charm(a, b, maxi(c, 0))
		"next": return run.proceed()
		"cookie": return run.buy_cookie(a)
		"take": return run.take_slip(a, b)
		"leave_slips": return run.leave_slips()
		"slip": return run.buy_open_slip(a)
		"buy_charm": return run.buy_charm(a)
		"drop_charm": return run.drop_charm(a)
		"sell": return run.sell(a)
		"move": return run.move_fortune(a, b)
		"order": return run.order(a, b, maxi(c, 0))
		"restock": return run.restock()
		"day": return run.next_day()
		"give_up": return run.give_up()
		"write": return true
	return false
