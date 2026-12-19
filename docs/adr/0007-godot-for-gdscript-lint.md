# Godot lints GDScript

Status: accepted (2026-12-19)

Use Godot's compiler as the linter so the checks follow the engine version that runs the game. Untyped declarations, unused locals and parameters, shadowing, integer division and unreachable code fail compilation. Annotate intentional integer division at the operation so its truncation stays exact.

Unsafe property access, method access, call arguments and casts remain warnings. The first audit on Godot 4.8 counted 65 property access, 316 method access, 1,116 call argument and 29 cast diagnostics on main. Dynamic data and engine calls need a separate pass before these can become errors.

CI runs `tests/lint.sh` before the test suite. It compiles tracked project scripts, including tests and tools. Godot excludes addon warnings through its default project setting. Monitor the GDScript lint step on each branch. To roll back a rule, set its severity to Warning in `project.godot`.
