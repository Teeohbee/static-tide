extends GameSuite
# Telling (docs/spec.md, plan Q10): always tell. A solved job's telling is the client's lines and what they change:
# the job pays, closes, and sets whatever flags its data names. There's no branching on what you tell, and a job
# is told once.

func solve_job_1() -> void:
	GameState.jobs = {"job_1": {"state": JobBook.SOLVED, "picks": ["MIRA", "FLOODGATE OPS", "YUKI", "HELD", "CANCELLED"]}}


func test_a_solved_job_is_waiting_to_be_told() -> void:
	assert_str(JobBook.job_to_tell(GameState.jobs)).is_equal("")
	solve_job_1()
	assert_str(JobBook.job_to_tell(GameState.jobs)).is_equal("job_1")


func test_the_telling_is_the_clients_lines_then_pay_and_closing() -> void:
	var telling := JobBook.telling(GameState.jobs, "job_1")
	assert_bool(telling.is_empty()).is_false()
	assert_str(telling.lines[0].who).is_equal("Hex")
	assert_array(telling.effects).contains([StoryEffect.pay(job_1_pay()), StoryEffect.close_job("job_1")])


func test_telling_pays_closes_the_job_and_sets_its_flags() -> void:
	solve_job_1()
	GameState.credits = 10
	GameState.apply_story_effects(JobBook.telling(GameState.jobs, "job_1").effects)
	assert_int(GameState.credits).is_equal(10 + job_1_pay())
	assert_str(JobBook.state(GameState.jobs, "job_1")).is_equal(JobBook.TOLD)
	assert_bool(GameState.flag("job_1_told")).is_true()
	assert_str(JobBook.job_to_tell(GameState.jobs)).is_equal("")


func test_a_told_job_leaves_the_board() -> void:
	solve_job_1()
	GameState.apply_story_effects(JobBook.telling(GameState.jobs, "job_1").effects)
	var app := BoardApp.new(GameState.jobs, GameState.word_bank)
	assert_int(app.screen).is_equal(BoardApp.Screen.NO_JOB)


func test_closing_a_job_twice_pays_once() -> void:
	solve_job_1()
	GameState.credits = 0
	GameState.apply_story_effects(JobBook.telling(GameState.jobs, "job_1").effects)
	GameState.apply_story_effects(JobBook.telling(GameState.jobs, "job_1").effects)
	assert_int(GameState.credits).is_equal(job_1_pay())


func test_an_unknown_job_has_nothing_to_tell() -> void:
	assert_bool(JobBook.telling(GameState.jobs, "no_such_job").is_empty()).is_true()


func job_1_pay() -> int:
	return int(JobBook.load_job("job_1").pay)
