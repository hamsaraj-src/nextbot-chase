extends GutTest
## Nextbot voices: one distinct looping sound per bot, loud up close and silent far away.

const BOT_PATHS: Array[String] = [
	"res://game/nextbot/bots/placeholder_a.tres",
	"res://game/nextbot/bots/placeholder_b.tres",
	"res://game/nextbot/bots/placeholder_c.tres",
]


func test_every_bot_has_its_own_looping_sound() -> void:
	var sounds: Array[AudioStream] = []
	for path: String in BOT_PATHS:
		var bot: NextbotData = load(path) as NextbotData
		assert_not_null(bot.sound, path)
		assert_false(bot.sound in sounds, "%s sound is unique" % path)
		assert_eq((bot.sound as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD, path)
		assert_lt(bot.sound_full_distance, bot.sound_max_distance, path)
		sounds.append(bot.sound)


func test_full_volume_up_close_silent_far_away() -> void:
	assert_eq(Nextbot.voice_gain(0.0, 3.0, 40.0), 1.0)
	assert_eq(Nextbot.voice_gain(3.0, 3.0, 40.0), 1.0)
	assert_eq(Nextbot.voice_gain(40.0, 3.0, 40.0), 0.0)
	assert_eq(Nextbot.voice_gain(100.0, 3.0, 40.0), 0.0)


func test_gets_louder_as_it_closes_in() -> void:
	var previous: float = 0.0
	for d: int in range(40, -1, -1):
		var gain: float = Nextbot.voice_gain(float(d), 3.0, 40.0)
		assert_gte(gain, previous, "closer at %d m is not quieter" % d)
		previous = gain
	assert_almost_eq(Nextbot.voice_gain(21.5, 3.0, 40.0), 0.25, 0.001, "half way is a quarter")
