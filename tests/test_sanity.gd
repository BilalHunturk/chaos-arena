extends TestCase


func test_tuning_loaded():
	assert_eq(Tuning.TICK_RATE, 60)


func test_input_empty():
	var f := InputFrame.empty()
	assert_eq(f.move, Vector2.ZERO)
	assert_true(not f.dash)


func test_ticks_helper():
	assert_eq(ticks(1.0), Tuning.TICK_RATE)
	assert_eq(ticks(0.5), Tuning.TICK_RATE / 2)
