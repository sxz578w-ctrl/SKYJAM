extends Control

signal start_requested
signal multiplayer_requested
signal language_changed(is_english: bool)
signal appearance_changed(is_light: bool)

const MENU_BACKGROUND: Texture2D = preload("res://assets/skyjam_menu.svg")
const APP_ICON: Texture2D = preload("res://assets/skyjam_icon.svg")

var _is_english: bool = false
var _light_theme: bool = false
var _loading_elapsed: float = 0.0
var _loading_complete: bool = false
var _hold_loading: bool = false
var _loading_override: String = ""
var _background_shade: ColorRect

var _loading_root: Control
var _loading_bar: ProgressBar
var _loading_status: Label
var _main_root: Control
var _modal_root: Control
var _modal_title: Label
var _modal_body: Label
var _modal_language_button: Button
var _modal_theme_button: Button

var _play_button: Button
var _co_op_button: Button
var _settings_button: Button
var _guide_button: Button
var _exit_button: Button
var _language_button: Button
var _theme_button: Button
var _description_label: Label
var _profile_title: Label
var _profile_detail: Label
var _level_track: ProgressBar
var _mission_title: Label
var _mission_detail: Label
var _footer_label: Label
var _gold_label: Label
var _gem_label: Label
var _store_button: Button
var _statistics_button: Button
var _tasks_button: Button
var _challenges_button: Button
var _achievements_button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_main_menu()
	_build_modal()
	_build_loading_screen()
	_main_root.visible = false
	_loading_root.visible = true
	set_process(true)

func _process(delta: float) -> void:
	if _loading_complete:
		return
	_loading_elapsed += delta
	if is_instance_valid(_loading_bar):
		_loading_bar.value = clampf(_loading_elapsed / 1.85 * 100.0, 0.0, 100.0)
	if is_instance_valid(_loading_status):
		if not _loading_override.is_empty():
			_loading_status.text = _loading_override
		elif _loading_elapsed < 0.52:
			_loading_status.text = "تهيئة عالم الجزر العائمة" if not _is_english else "Preparing floating islands"
		elif _loading_elapsed < 1.12:
			_loading_status.text = "تجهيز طاقم الطقس" if not _is_english else "Preparing the weather crew"
		else:
			_loading_status.text = "ضبط أجهزة الطقس" if not _is_english else "Calibrating weather anchors"
	if _loading_elapsed >= 1.85 and not _hold_loading:
		_loading_complete = true
		_loading_root.visible = false
		_main_root.visible = true

func show_loading_screen(status_text: String = "") -> void:
	_loading_complete = false
	_hold_loading = true
	_loading_elapsed = 0.0
	_loading_override = status_text
	_loading_bar.value = 5.0
	_loading_root.visible = true
	_main_root.visible = false

func finish_loading_screen() -> void:
	_loading_bar.value = 100.0
	_loading_override = "اكتمل التحميل، أهلاً بك!" if not _is_english else "Ready! Welcome aboard."
	_loading_status.text = _loading_override
	_hold_loading = false
	_loading_complete = true
	_loading_root.visible = false
	_main_root.visible = true
	_loading_override = ""

func _build_main_menu() -> void:
	_main_root = Control.new()
	_main_root.name = "MainMenu"
	_main_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_main_root)

	var background := TextureRect.new()
	background.texture = MENU_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_root.add_child(background)

	_background_shade = ColorRect.new()
	_background_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background_shade.color = Color(0.015, 0.055, 0.11, 0.31)
	_background_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_root.add_child(_background_shade)

	_build_profile_card()
	_build_resource_bar()
	_build_side_navigation()
	_build_mission_card()
	_build_menu_card()
	_build_footer()
	_refresh_progression_summary()

func _build_profile_card() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.025
	panel.anchor_top = 0.035
	panel.anchor_right = 0.36
	panel.anchor_bottom = 0.19
	_style_panel(panel, false)
	_main_root.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)

	var avatar := TextureRect.new()
	avatar.texture = APP_ICON
	avatar.custom_minimum_size = Vector2(78, 78)
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(avatar)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 4)
	row.add_child(details)

	_profile_title = _label("قائد الطاقم", 23, Color(1.0, 0.88, 0.57))
	details.add_child(_profile_title)

	_profile_detail = _label("المستوى 01   •   0 / 100 خبرة", 15, Color(0.85, 0.92, 1.0))
	details.add_child(_profile_detail)

	var level_track := ProgressBar.new()
	_level_track = level_track
	level_track.min_value = 0
	level_track.max_value = 100
	level_track.value = 0
	level_track.show_percentage = false
	level_track.custom_minimum_size = Vector2(0, 8)
	_style_progress(level_track, Color(0.13, 0.28, 0.42), Color(0.94, 0.70, 0.26))
	details.add_child(level_track)

	var badge := _label("وضع الاختبار المبكر  •  PC", 12, Color(0.57, 0.86, 0.96))
	details.add_child(badge)

func _build_resource_bar() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.62
	panel.anchor_top = 0.025
	panel.anchor_right = 0.975
	panel.anchor_bottom = 0.125
	_style_panel(panel, false)
	_main_root.add_child(panel)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)

	_gold_label = _label("🪙  0 Sky Bolts", 17, Color(1.0, 0.84, 0.38))
	row.add_child(_gold_label)
	var gold_plus := _small_button("+")
	gold_plus.custom_minimum_size = Vector2(42, 38)
	gold_plus.pressed.connect(func(): _open_modal("store"))
	row.add_child(gold_plus)

	_gem_label = _label("XP  0", 17, Color(0.72, 0.80, 1.0))
	row.add_child(_gem_label)
	var gem_plus := _small_button("+")
	gem_plus.custom_minimum_size = Vector2(42, 38)
	gem_plus.pressed.connect(func(): _open_modal("statistics"))
	row.add_child(gem_plus)

	var gifts := _small_button("🎁")
	gifts.custom_minimum_size = Vector2(42, 38)
	gifts.pressed.connect(func(): _open_modal("gifts"))
	row.add_child(gifts)

	var calendar := _small_button("▦")
	calendar.custom_minimum_size = Vector2(42, 38)
	calendar.pressed.connect(func(): _open_modal("tasks"))
	row.add_child(calendar)

	var inbox := _small_button("✉")
	inbox.custom_minimum_size = Vector2(42, 38)
	inbox.pressed.connect(func(): _open_modal("inbox"))
	row.add_child(inbox)

func _build_side_navigation() -> void:
	var navigation := VBoxContainer.new()
	navigation.anchor_left = 0.02
	navigation.anchor_top = 0.27
	navigation.anchor_right = 0.145
	navigation.anchor_bottom = 0.67
	navigation.add_theme_constant_override("separation", 8)
	_main_root.add_child(navigation)

	_tasks_button = _menu_button("▣  أهداف الرحلة", false)
	_tasks_button.custom_minimum_size = Vector2(142, 56)
	_tasks_button.pressed.connect(func(): _open_modal("tasks"))
	navigation.add_child(_tasks_button)

	_challenges_button = _menu_button("🏆  التحديات", false)
	_challenges_button.custom_minimum_size = Vector2(142, 56)
	_challenges_button.pressed.connect(func(): _open_modal("challenges"))
	navigation.add_child(_challenges_button)

	_achievements_button = _menu_button("✦  الإنجازات", false)
	_achievements_button.custom_minimum_size = Vector2(142, 56)
	_achievements_button.pressed.connect(func(): _open_modal("achievements"))
	navigation.add_child(_achievements_button)

func _build_mission_card() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.17
	panel.anchor_top = 0.70
	panel.anchor_right = 0.49
	panel.anchor_bottom = 0.94
	_style_panel(panel, true)
	_main_root.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	panel.add_child(content)

	_mission_title = _label("مهمتك الأولى", 22, Color(1.0, 0.85, 0.43))
	content.add_child(_mission_title)

	_mission_detail = _label("أصلح أجهزة الرياح والمطر والبرق قبل أن تبتلع العاصفة الجزيرة.", 16, Color(0.94, 0.97, 1.0))
	_mission_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_mission_detail)

	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 8)
	content.add_child(tags)
	for tag_text in ["1–4 لاعبين", "عالم عائم", "تعاون"]:
		var tag := Label.new()
		tag.text = tag_text
		tag.add_theme_font_size_override("font_size", 13)
		tag.add_theme_color_override("font_color", Color(0.56, 0.85, 0.96))
		tags.add_child(tag)

func _build_menu_card() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.625
	panel.anchor_top = 0.135
	panel.anchor_right = 0.975
	panel.anchor_bottom = 0.95
	_style_panel(panel, true)
	_main_root.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	panel.add_child(content)

	var brand := HBoxContainer.new()
	brand.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_theme_constant_override("separation", 10)
	content.add_child(brand)

	var icon := TextureRect.new()
	icon.texture = APP_ICON
	icon.custom_minimum_size = Vector2(82, 82)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	brand.add_child(icon)

	var brand_text := VBoxContainer.new()
	brand_text.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_theme_constant_override("separation", 0)
	brand.add_theme_constant_override("separation", 0)
	brand.add_child(brand_text)

	var title := _label("SKYJAM", 48, Color(1.0, 0.78, 0.31))
	title.add_theme_color_override("font_outline_color", Color(0.025, 0.08, 0.16))
	title.add_theme_constant_override("outline_size", 8)
	brand_text.add_child(title)

	var subtitle := _label("طَاقَمُ الطَّقْس", 19, Color(0.91, 0.97, 1.0))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand_text.add_child(subtitle)

	var tagline := _label("معاً نعيد التوازن إلى العالم", 16, Color(0.72, 0.87, 0.97))
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(tagline)

	var divider := HSeparator.new()
	divider.add_theme_color_override("separator_color", Color(0.80, 0.67, 0.40, 0.65))
	content.add_child(divider)

	_description_label = _label("رحلة تعاونية بين الجزر العائمة. تحكّم بالطقس، أنقذ الطاقم، واصنع قصتك.", 15, Color(0.88, 0.94, 1.0))
	_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_description_label)

	_play_button = _menu_button("▶   ابدأ المغامرة", true)
	_play_button.pressed.connect(func(): start_requested.emit())
	content.add_child(_play_button)

	_co_op_button = _menu_button("♟   اللعب الجماعي", false)
	_co_op_button.pressed.connect(func(): multiplayer_requested.emit())
	content.add_child(_co_op_button)

	_store_button = _menu_button("▣   المتجر", false)
	_store_button.pressed.connect(func(): _open_modal("store"))
	content.add_child(_store_button)

	_statistics_button = _menu_button("▥   الإحصائيات", false)
	_statistics_button.pressed.connect(func(): _open_modal("statistics"))
	content.add_child(_statistics_button)

	_settings_button = _menu_button("⚙   الإعدادات", false)
	_settings_button.pressed.connect(func(): _open_modal("settings"))
	content.add_child(_settings_button)

	_guide_button = _menu_button("✦   كيف تلعب؟", false)
	_guide_button.pressed.connect(func(): _open_modal("guide"))
	content.add_child(_guide_button)

	var small_row := HBoxContainer.new()
	small_row.alignment = BoxContainer.ALIGNMENT_CENTER
	small_row.add_theme_constant_override("separation", 12)
	content.add_child(small_row)

	_language_button = _small_button("EN")
	_language_button.pressed.connect(_toggle_language)
	small_row.add_child(_language_button)

	_theme_button = _small_button("☼")
	_theme_button.pressed.connect(_toggle_theme)
	small_row.add_child(_theme_button)

	_exit_button = _small_button("خروج")
	_exit_button.pressed.connect(func(): get_tree().quit())
	small_row.add_child(_exit_button)

func _build_footer() -> void:
	_footer_label = _label("SKYJAM  •  نسخة اختبار مبكر 0.2.0   |   الإطلاق التجاري المستهدف: PC", 13, Color(0.91, 0.96, 1.0))
	_footer_label.anchor_left = 0.02
	_footer_label.anchor_top = 0.955
	_footer_label.anchor_right = 0.98
	_footer_label.anchor_bottom = 0.995
	_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_root.add_child(_footer_label)

func _build_modal() -> void:
	_modal_root = Control.new()
	_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_root.visible = false
	_main_root.add_child(_modal_root)

	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.01, 0.025, 0.06, 0.75)
	_modal_root.add_child(overlay)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -245
	panel.offset_top = -205
	panel.offset_right = 245
	panel.offset_bottom = 205
	_style_panel(panel, true)
	_modal_root.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	_modal_title = _label("الإعدادات", 28, Color(1.0, 0.82, 0.42))
	_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_modal_title)

	_modal_body = _label("", 17, Color(0.91, 0.96, 1.0))
	_modal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body.custom_minimum_size = Vector2(0, 105)
	_modal_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_modal_body)

	_modal_language_button = _menu_button("اللغة: العربية", false)
	_modal_language_button.pressed.connect(_toggle_language)
	content.add_child(_modal_language_button)

	_modal_theme_button = _menu_button("المظهر: داكن", false)
	_modal_theme_button.pressed.connect(_toggle_theme)
	content.add_child(_modal_theme_button)

	var back := _menu_button("العودة إلى القائمة", true)
	back.pressed.connect(func(): _modal_root.visible = false)
	content.add_child(back)

func _build_loading_screen() -> void:
	_loading_root = Control.new()
	_loading_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_loading_root)

	var background := TextureRect.new()
	background.texture = MENU_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_root.add_child(background)

	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.015, 0.045, 0.09, 0.58)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_root.add_child(overlay)

	var center := VBoxContainer.new()
	center.anchor_left = 0.5
	center.anchor_top = 0.5
	center.anchor_right = 0.5
	center.anchor_bottom = 0.5
	center.offset_left = -245
	center.offset_top = -170
	center.offset_right = 245
	center.offset_bottom = 170
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 18)
	_loading_root.add_child(center)

	var icon := TextureRect.new()
	icon.texture = APP_ICON
	icon.custom_minimum_size = Vector2(120, 120)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	center.add_child(icon)

	var logo := _label("SKYJAM", 54, Color(1.0, 0.80, 0.37))
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.13))
	logo.add_theme_constant_override("outline_size", 9)
	center.add_child(logo)

	var tagline := _label("طَاقَمُ الطَّقْس", 20, Color(0.9, 0.97, 1.0))
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(tagline)

	_loading_status = _label("تهيئة عالم الجزر العائمة", 16, Color(0.86, 0.94, 1.0))
	_loading_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_loading_status)

	_loading_bar = ProgressBar.new()
	_loading_bar.min_value = 0
	_loading_bar.max_value = 100
	_loading_bar.value = 0
	_loading_bar.show_percentage = false
	_loading_bar.custom_minimum_size = Vector2(410, 14)
	_style_progress(_loading_bar, Color(0.035, 0.10, 0.19), Color(0.98, 0.72, 0.28))
	center.add_child(_loading_bar)

	var version := _label("BUILD 0.3.0  •  EXPANDED SYSTEMS QA", 12, Color(0.65, 0.83, 0.96))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(version)

func _open_modal(mode: String) -> void:
	_modal_root.visible = true
	_modal_language_button.visible = mode == "settings"
	_modal_theme_button.visible = mode == "settings"

	match mode:
		"guide":
			_modal_title.text = "كيف تلعب؟" if not _is_english else "HOW TO PLAY"
			_modal_body.text = "1. اختر الجزيرة والتخصص من Flight Deck.\n2. ثبّت أجهزة الرياح والمطر والبرق بالأداة المطابقة.\n3. أكمل هدف الجزيرة الخاص: توربين الغابة، خزان الواحة، أو منارة الجليد.\n4. اقترب من Weather Conduit وادمج أداتين مختلفتين خلال 9 ثوانٍ؛ أضف الثالثة لتناغم خارق.\n5. استعد لأحداث الطقس وأنقذ الطاقم.\n6. عند ظهور Sky Colossus، ثبّت وصلات الرياح والمطر والبرق.\n7. عد إلى منصة السفينة أو منارة الطيار، ثم استخدم Sky Bolts في ترقيات الورشة." if not _is_english else "1. Choose an island and role from the Flight Deck.\n2. Stabilize Wind, Rain and Lightning anchors with matching tools.\n3. Complete the biome objective: Forest Turbine, Oasis Reservoir or Frost Beacon.\n4. Combine two different tools at the Weather Conduit within 9 seconds; add the third for a Super Combo.\n5. React to weather events and rescue crew.\n6. When Sky Colossus arrives, stabilize its Wind, Rain and Lightning tethers.\n7. Extract at the airship pad or Pilot beacon, then spend Sky Bolts on Workshop upgrades."
		"settings":
			_modal_title.text = "الإعدادات" if not _is_english else "SETTINGS"
			_modal_body.text = "خصّص لغة الواجهة والمظهر. يمكن تغييرهما أثناء اللعب." if not _is_english else "Customize the interface language and appearance. Both can be changed at any time."
		"store":
			_modal_title.text = "المتجر والورشة" if not _is_english else "STORE & WORKSHOP"
			_modal_body.text = "لا توجد مدفوعات حقيقية أو مشتريات مميزة في نسخة QA. الترقيات المتاحة حالياً تُشترى بعملة Sky Bolts داخل Workshop على السفينة." if not _is_english else "Real-money purchases and premium items are disabled in this QA build. Available upgrades are purchased with earned Sky Bolts at the ship Workshop."
		"tasks":
			_modal_title.text = "أهداف الرحلة" if not _is_english else "VOYAGE OBJECTIVES"
			_modal_body.text = "في كل رحلة: ثبّت 3 أجهزة طقس، أكمل هدف الجزيرة الخاص، واجه العملاق السماوي عند ظهوره، ثم استخرج الطاقم. عمليات الإنقاذ والتركيبات تضيف إلى سجل الطاقم." if not _is_english else "Each voyage: stabilize 3 weather anchors, complete the biome objective, face Sky Colossus when it appears, then extract the crew. Rescues and combos are recorded in your crew statistics."
		"challenges":
			_modal_title.text = "التحدي الأسبوعي" if not _is_english else "WEEKLY CHALLENGE"
			var weekly_seed: int = ProgressionService.weekly_seed_for_time(Time.get_unix_time_from_system())
			_modal_body.text = "بذرة هذا الأسبوع: %d\nالإكمالات المسجلة: %d\nابدأ التحدي من Flight Deck للحصول على مكافأة أسبوعية لمرة واحدة." % [weekly_seed, ProgressionService.weekly_challenges_completed] if not _is_english else "This week's seed: %d\nRecorded completions: %d\nLaunch the challenge from the Flight Deck for a one-time weekly reward." % [weekly_seed, ProgressionService.weekly_challenges_completed]
		"achievements":
			_modal_title.text = "الإنجازات والكؤوس" if not _is_english else "ACHIEVEMENTS & TROPHIES"
			_modal_body.text = "انتصارات: %d\nهزائم Sky Colossus: %d\nتركيبات الطقس: %d\nعمليات الإنقاذ: %d\nتحديات أسبوعية: %d" % [ProgressionService.wins, ProgressionService.colossus_defeats, ProgressionService.total_combos, ProgressionService.total_rescues, ProgressionService.weekly_challenges_completed] if not _is_english else "Wins: %d\nSky Colossus defeats: %d\nWeather combos: %d\nCrew rescues: %d\nWeekly challenges: %d" % [ProgressionService.wins, ProgressionService.colossus_defeats, ProgressionService.total_combos, ProgressionService.total_rescues, ProgressionService.weekly_challenges_completed]
		"statistics":
			_modal_title.text = "إحصائيات الطاقم" if not _is_english else "CREW STATISTICS"
			_modal_body.text = "المستوى: %d\nالخبرة: %d\nSky Bolts: %d\nالجولات: %d\nالانتصارات: %d\nأفضل وقت: %s\nالتركيبات: %d\nالإنقاذ: %d" % [ProgressionService.level, ProgressionService.experience, ProgressionService.sky_bolts, ProgressionService.runs, ProgressionService.wins, _format_stat_time(ProgressionService.best_time), ProgressionService.total_combos, ProgressionService.total_rescues] if not _is_english else "Level: %d\nExperience: %d\nSky Bolts: %d\nRuns: %d\nWins: %d\nBest time: %s\nCombos: %d\nRescues: %d" % [ProgressionService.level, ProgressionService.experience, ProgressionService.sky_bolts, ProgressionService.runs, ProgressionService.wins, _format_stat_time(ProgressionService.best_time), ProgressionService.total_combos, ProgressionService.total_rescues]
		"gifts":
			_modal_title.text = "المكافآت" if not _is_english else "REWARDS"
			_modal_body.text = "لا توجد مكافآت يومية مفعّلة في نسخة الاختبار المبكر." if not _is_english else "Daily rewards are not active in this early test build."
		"inbox":
			_modal_title.text = "الإشعارات" if not _is_english else "INBOX"
			_modal_body.text = "ستظهر هنا أخبار الطاقم وتحديثات الرحلات." if not _is_english else "Crew news and voyage updates will appear here."
		_:
			_modal_title.text = "SKYJAM"
			_modal_body.text = ""

	_update_modal_buttons()


func _refresh_progression_summary() -> void:
	if not is_instance_valid(_profile_detail) or not is_instance_valid(_gold_label) or not is_instance_valid(_gem_label):
		return
	var level_value: int = ProgressionService.level
	var current_xp: int = posmod(ProgressionService.experience, 180)
	_profile_title.text = ProgressionService.crew_name
	if _is_english:
		_profile_detail.text = "LEVEL %02d   •   %d / 180 XP" % [level_value, current_xp]
		_gold_label.text = "🪙  %d" % ProgressionService.sky_bolts
		_gem_label.text = "XP  %d" % ProgressionService.experience
	else:
		_profile_detail.text = "المستوى %02d   •   %d / 180 خبرة" % [level_value, current_xp]
		_gold_label.text = "🪙  %d" % ProgressionService.sky_bolts
		_gem_label.text = "خبرة  %d" % ProgressionService.experience
	if is_instance_valid(_level_track):
		_level_track.value = float(current_xp) / 180.0 * 100.0

func _format_stat_time(seconds: float) -> String:
	if seconds <= 0.0:
		return "--:--"
	var total := int(floor(seconds))
	return "%02d:%02d" % [int(total / 60), total % 60]


func _update_modal_buttons() -> void:
	_modal_language_button.text = ("Language: English" if _is_english else "اللغة: العربية")
	_modal_theme_button.text = ("Appearance: Light" if _light_theme else "Appearance: Dark") if _is_english else ("المظهر: فاتح" if _light_theme else "المظهر: داكن")

func _toggle_language() -> void:
	_is_english = not _is_english
	_refresh_language()
	language_changed.emit(_is_english)

func _toggle_theme() -> void:
	_light_theme = not _light_theme
	_refresh_theme()
	appearance_changed.emit(_light_theme)

func set_language(value: bool) -> void:
	_is_english = value
	_refresh_language()

func set_menu_theme(value: bool) -> void:
	_light_theme = value
	_refresh_theme()

func _refresh_language() -> void:
	if not is_instance_valid(_main_root):
		return
	_main_root.layout_direction = Control.LAYOUT_DIRECTION_LTR if _is_english else Control.LAYOUT_DIRECTION_RTL
	_play_button.text = "▶   START ADVENTURE" if _is_english else "▶   ابدأ المغامرة"
	_co_op_button.text = "♟   MULTIPLAYER" if _is_english else "♟   اللعب الجماعي"
	_settings_button.text = "⚙   SETTINGS" if _is_english else "⚙   الإعدادات"
	_store_button.text = "▣   STORE" if _is_english else "▣   المتجر"
	_statistics_button.text = "▥   STATISTICS" if _is_english else "▥   الإحصائيات"
	_tasks_button.text = "▣   VOYAGE OBJECTIVES" if _is_english else "▣   أهداف الرحلة"
	_challenges_button.text = "🏆   CHALLENGES" if _is_english else "🏆   التحديات"
	_achievements_button.text = "✦   ACHIEVEMENTS" if _is_english else "✦   الإنجازات"
	_guide_button.text = "✦   HOW TO PLAY" if _is_english else "✦   كيف تلعب؟"
	_exit_button.text = "EXIT" if _is_english else "خروج"
	_language_button.text = "AR" if _is_english else "EN"
	_description_label.text = "Explore living sky islands, command the weather, and bring your crew home." if _is_english else "استكشف الجزر الحية، تحكّم بالطقس، وأعد طاقمك بسلام."
	_refresh_progression_summary()
	_mission_title.text = "FIRST MISSION" if _is_english else "مهمتك الأولى"
	_mission_detail.text = "Stabilize the Wind, Rain, and Lightning anchors before the storm consumes the island." if _is_english else "أصلح أجهزة الرياح والمطر والبرق قبل أن تبتلع العاصفة الجزيرة."
	_footer_label.text = "SKYJAM  •  EXPANDED SYSTEMS QA 0.3.0  |  COMMERCIAL TARGET: PC" if _is_english else "SKYJAM  •  نسخة QA موسعة 0.3.0   |   الإطلاق التجاري المستهدف: PC"
	_update_modal_buttons()

func _refresh_theme() -> void:
	_theme_button.text = "☾" if _light_theme else "☼"
	if is_instance_valid(_background_shade):
		_background_shade.color = Color(0.015, 0.055, 0.11, 0.12) if _light_theme else Color(0.015, 0.055, 0.11, 0.31)
	if is_instance_valid(_main_root):
		for item in _main_root.find_children("*", "PanelContainer", true, false):
			var panel := item as PanelContainer
			if panel == null:
				continue
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.18, 0.34, 0.48, 0.94) if _light_theme else Color(0.025, 0.075, 0.14, 0.91)
			style.border_color = Color(0.94, 0.77, 0.46, 0.98)
			style.set_border_width_all(2)
			style.set_corner_radius_all(20)
			style.content_margin_left = 18
			style.content_margin_right = 18
			style.content_margin_top = 13
			style.content_margin_bottom = 13
			panel.add_theme_stylebox_override("panel", style)
	_update_modal_buttons()

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.015, 0.04, 0.08, 0.9))
	label.add_theme_constant_override("outline_size", 2)
	return label

func _menu_button(value: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(0, 54 if primary else 46)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 19 if primary else 16)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.95, 0.65, 0.20, 0.98) if primary else Color(0.055, 0.14, 0.26, 0.94)
	normal.border_color = Color(1.0, 0.87, 0.49) if primary else Color(0.35, 0.67, 0.83, 0.92)
	normal.set_border_width_all(2 if primary else 1)
	normal.set_corner_radius_all(13)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1.0, 0.76, 0.31) if primary else Color(0.10, 0.25, 0.42, 1.0)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.82, 0.49, 0.12) if primary else Color(0.08, 0.19, 0.34, 1.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color(0.08, 0.12, 0.18) if primary else Color(0.93, 0.97, 1.0))
	button.add_theme_color_override("font_hover_color", Color(0.04, 0.08, 0.14))
	return button

func _small_button(value: String) -> Button:
	var button := _menu_button(value, false)
	button.custom_minimum_size = Vector2(78, 38)
	button.add_theme_font_size_override("font_size", 14)
	return button

func _style_panel(panel: PanelContainer, gold_border: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.075, 0.14, 0.91)
	style.border_color = Color(0.89, 0.68, 0.33, 0.96) if gold_border else Color(0.33, 0.65, 0.85, 0.96)
	style.set_border_width_all(2 if gold_border else 1)
	style.set_corner_radius_all(20)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 13
	style.content_margin_bottom = 13
	panel.add_theme_stylebox_override("panel", style)

func _style_progress(progress: ProgressBar, background_color: Color, fill_color: Color) -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = background_color
	background.set_corner_radius_all(8)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(8)
	progress.add_theme_stylebox_override("background", background)
	progress.add_theme_stylebox_override("fill", fill)
