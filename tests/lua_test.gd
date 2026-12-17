extends Node
## The Lua inside the programmable computers and the DUDE-16.

var failed := 0

func check(what: String, ok: bool) -> void:
	print("LUATEST %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failed += 1

func _objects() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_COUNT))

func _ready() -> void:
	var said: Array = []
	var routed: Array = []
	var res := LuaVM.run_env('print("got", funnel) if input() == "go" then sort(funnel, 3) end port = twice(4)',
		{"funnel": "coal", "port": 0}, {
			"print": func(a: Array): said.append(a); return 0,
			"input": func(_a: Array): return "go",
			"sort": func(a: Array): routed.append(a); return 0,
			"twice": func(a: Array): return a[0] * 2.0})
	check("a program can call what the computer gives it", not res.has("err"))
	check("print reaches the console", said == [["got", "coal"]])
	check("sort picks a port", routed.size() == 1 and routed[0][0] == "coal" and int(routed[0][1]) == 3)
	check("answers come back", res.get("env", {}).get("port") == 8.0)
	var tangled := 'local function deep(n) if n < 1 then return 0 end return deep(n - 1) end ' \
		+ 'function f(n) return deep(n) end f(3) t = {} t.me = t setmetatable(t, t) ' \
		+ 'function mk() local c = 0 return function() c = c + 1 return c end end k = mk() x = k() + k()'
	check("closures count", LuaVM.run_env(tangled, {"x": 0}).get("env", {}).get("x") == 3.0)
	var before := _objects()
	for i in 50:
		LuaVM.run_env(tangled, {"x": 0})
	check("a finished program leaves nothing behind (%d)" % (_objects() - before), _objects() == before)
	_cabinet()
	before = _objects()
	for i in 5:
		_cabinet()
	check("a removed cabinet leaves nothing behind (%d)" % (_objects() - before), _objects() == before)
	print("LUATEST done, %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)

func _cabinet() -> void:
	var con := ArcadeConsole.new()
	var shell := ArcadeShell.new(con)
	shell.edit = ArcadeEdit.new(con, shell)
	for c in ArcadeCarts.shelf():
		con.boot(c)
		for i in 3:
			con.step(1.0 / 60.0)
		if con.crashed:
			check("%s runs: %s" % [c.name, con.crash_msg], false)
	shell.edit.open(con.cart)
