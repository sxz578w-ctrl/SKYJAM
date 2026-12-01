# SKYJAM — Technical Design Document (TDD) v1.1

**الحالة:** وثيقة هندسية لخارطة V0.3–V0.7  
**الأساس الحالي:** Godot 4.7.2، GDScript، Compatibility Renderer، Windows PC هدف الإطلاق التجاري، Android QA داخلي فقط.  
**النقل الحالي:** ENet عبر LAN للاختبار؛ Steam Lobby + Steam Networking مخططان لنسخة PC التجارية بعد Spike تقني.

> أسماء الوحدات التالية تمثل المعمارية المستهدفة. المستودع الحالي ما زال يستخدم سكربت لعب مركزي كبير في scripts/main.gd مع GameRules وNetworkService وبعض سكربتات الواجهة والتحكم. يبدأ V0.3 بتقسيم المسؤوليات واختبار الرجوع؛ لا نفترض أن كل خدمة مستقلة منفذة الآن.

## 1. الانتقال المعماري

| الوحدة المستهدفة | المسؤولية | المخرجات |
|---|---|---|
| AppBootstrap | الإعدادات واللغة والمنصة وشاشة البداية | AppConfig / MainMenu |
| GameSession | حالة الجلسة واللاعبين والمضيف | SessionState |
| MissionDirector | توقيت المهمة وشروط الفوز والفشل | MissionState |
| IslandDirector | اختيار الجزيرة وSeed وبناء القطع | IslandRuntime / SpawnPoints |
| WeatherDirector | Storm Pressure والأحداث | WeatherState |
| ToolSystem | التحقق من الأداة والتبريد والأثر | ToolRequest / ToolResult |
| ComboSystem | نافذة التناغم والمكافآت | ComboState |
| PhysicsInteractionService | قوى الطقس وحدود الأجسام | PhysicsImpulse |
| CrewRoleService | التخصصات والقدرات | CrewLoadout |
| AirshipProgression | الموارد والترقيات والحفظ | ProfileProgress |
| IncidentRecorder | سجل الحوادث والتقرير | IncidentEvent[] |
| PlatformAdapters | ENet وSteam دون ربط منطق اللعبة بالمزود | INetworkTransport / ILobbyProvider |

طبقة UI تقرأ حالة اللعبة وترسل أوامر/طلبات فقط. لا تمنح الموارد ولا تحسم نجاح المهمة. MissionDirector ينسق الأنظمة ولا يحتوي تفاصيل الرسم أو النقل الشبكي.

## 2. بنية المشاهد والمجلدات المستهدفة

| المسار | المحتوى المتوقع |
|---|---|
| scenes/app/ | boot, main_menu, loading_screen, airship_hub |
| scenes/world/ | island_root, biome_chunks, weather_event_setpieces |
| scenes/player/ | player, player_visual, role_ability_fx |
| scenes/interactables/ | weather_anchor, weather_conduit, cargo_crate |
| scripts/core/ | app_bootstrap, event_bus, state_machine |
| scripts/mission/ | mission_director, objective_manager, incident_recorder |
| scripts/weather/ | weather_director, weather_event, combo_system |
| scripts/physics/ | wind_field, water_interaction, lightning_network |
| scripts/network/ | session_service, enet_transport, steam_transport |
| scripts/player/ | player_controller, crew_role_service, rescue_service |
| scripts/progression/ | airship_progression, profile_save, upgrade_catalog |
| data/ | islands, missions, tools, weather_events, roles, upgrades |
| tests/ | unit, integration, network, performance, device |

تُنقل الوظائف تدريجياً من scripts/main.gd، مع إبقاء اختبار تشغيل القائمة واللعبة قائماً في كل خطوة.

## 3. نماذج البيانات

| Resource | الحقول الأساسية | قواعد التحقق |
|---|---|---|
| IslandDefinition | id, biome_id, chunk_pool, anchor_slots, safe_spawn_points, event_pool, seed_version | 3 Anchor slots، Spawn آمن، مسارات متصلة |
| BiomeDefinition | id, palette, hazard_tags, wind_profile, surface_profile, ambient_audio | لكل خطر تحذير وقاعدة واضحة |
| MissionDefinition | id, island_id, objective_set, storm_rate, time_budget, reward_profile | قابلة للإكمال Solo وCo-op |
| WeatherEventDefinition | id, duration, warning_time, modifiers, affected_zones, cooldown | لا تتعارض الأحداث مع الفوز |
| ToolDefinition | id, cooldown, radius, force_cap, charge_cost, valid_targets | Allowlist للأدوات |
| CrewRoleDefinition | id, active_ability, passive_modifier, charges, cooldown, solo_fallback | لا يحجب هدفاً أساسياً عن Solo |
| ShipUpgradeDefinition | id, category, cost, prerequisite, modifier, cosmetic_flag | لا Pay-to-win |

تُخزن التعريفات كموارد Godot قابلة للمراجعة. تضاف schema_version إلى الحفظ وSeed حتى يمكن إعادة إنتاج تحديات Daily/Weekly بعد تحديث المحتوى.

## 4. توليد الجزر والبذور

- IslandDirector يستقبل IslandDefinition وSeed وContentVersion.
- يختار LayoutPreset صالحاً للبيئة ويربط Authored Chunks عبر نقاط اتصال معروفة.
- يوزع الموارد والشحنات والعقبات على Spawn Slots وفق قواعد المسافة والوصول.
- يختار Weather Pattern متوافقاً مع الجزيرة والمهمة.
- يحجز الأهداف وSpawn وExtraction قبل الزينة والمؤثرات.
- يسجل Seed وLayoutPreset وContentVersion في MissionState وIncidentReport.

| المبدأ | التنفيذ | منع الحالات السيئة |
|---|---|---|
| Determinism | PRNG مهيأ ببذرة المهمة | لا Random غير مرتبط بالبذرة للأهداف |
| Reachability | فحص اتصال الأهداف ومناطق الوصول | رفض التخطيط أو إعادة المحاولة |
| Fairness | موازنة المسافة من Spawn إلى Anchors وExtraction | لا هدف بعيد بشكل غير عادل |
| Compatibility | توافق Tags بين الجزيرة والحدث والمهمة | لا نمط طقس يجعل الهدف مستحيلاً |

## 5. الفيزياء والتفاعلات

| فئة الجسم | Godot Body | شبكي؟ | القاعدة |
|---|---|---|---|
| Player | CharacterBody3D | نعم | المضيف مصدر الحقيقة للحركة الحرجة |
| Objective Device | StaticBody3D أو Node3D بحالة منطقية | الحالة فقط | الحل لا يعتمد على اصطدام عشوائي |
| Cargo / Light Props | RigidBody3D | أجسام قريبة ومحدودة فقط | مزامنة منخفضة المعدل أو Snapshot حدثي |
| Decorative | Mesh/Node3D | لا | محلي أو مولد بالبذرة |
| Fixed Geometry | StaticBody3D | لا | ثابت لكل نسخة تخطيط |

### 5.1 Wind Field

يمثل الهواء كحقل قوة محدود حول Wind Source أو Event Zone. الصيغة التصميمية:

`a = direction × strength × falloff(distance)`

ثم تُحوّل إلى Impulse محدود وفق كتلة الجسم وميزانية القوة. لا تطبق الرياح على كل الأجسام؛ فقط الأجسام القابلة للدفع أو الأهداف المحددة.

- MaxImpulse وMaxLinearVelocity لكل فئة جسم.
- تطبيق مقاومة/تخميد لمنع الحركة غير المحدودة.
- المؤثرات المرئية محلية؛ يرسل المضيف حدث بداية الرياح وبذرته وحالته.

### 5.2 Rain / Water

لا تنفذ محاكاة سوائل حرة في V0.3. تستخدم WaterVolume وReservoirLevel وWetSurface tags. المطر يغير قيمة خزان أو يفعّل آلية ضمن حدود ثابتة؛ البلل Material State محلي، بينما تزامن القيمة المنطقية فقط.

### 5.3 Lightning / Energy Graph

يمثل البرق شبكة موصلات وعقد طاقة. كل Conductor لديه node_id وروابط مسموحة وسعة/حالة. يتحقق المضيف من مدى الأداة وصلاحية العقدة والتبريد ثم يحدث الطاقة. VFX ليس مصدر الحقيقة.

### 5.4 Weather Combos — قيم Prototype

| التركيبة | النافذة | تغير Storm Pressure | مكافأة Anchor |
|---|---|---|---|
| Wind + Rain | أداتان مختلفتان قرب Weather Conduit خلال 9 ثوانٍ | خفض 10 نقاط | Rain Anchor +24 |
| Rain + Lightning | النافذة نفسها | خفض 10 نقاط | Lightning Anchor +24 |
| Wind + Lightning | النافذة نفسها | خفض 8 نقاط | Wind Anchor +24 |
| الأدوات الثلاث | الأدوات الثلاث خلال نافذة الفريق | خفض 22 نقطة | زيادة 18 نقطة لكل Anchor غير مكتمل |

القيم قابلة للضبط قبل الإطلاق. يتحقق المضيف من Peer ID، الأداة، Cooldown، القرب، عدم تكرار الأداة، انتهاء النافذة وحالة المهمة. لا يقبل العميل نتيجة Combo نهائية.

### 5.5 Dynamic Events & Rescue

| النظام | قيم Prototype الحالية | قرار V0.3+ |
|---|---|---|
| Wind Gust | 15 ثانية؛ دفعات متباعدة تؤثر في الصناديق واللاعب القريب | EventDefinition بنطاق Zones وقوة حسب الجزيرة |
| Rain Surge | 18 ثانية؛ يخفض ضغط العاصفة بمقدار 0.22 نقطة/ثانية | ربطه بخزانات/أسطح الماء ومنع السهولة الزائدة |
| Lightning Surge | 14 ثانية؛ يزيد معدل الضغط بمقدار 0.52 نقطة/ثانية فوق الأساس | إنذار مسبق وموصلات قابلة للعزل |
| Crew Rescue | يعاد اللاعب إلى Spawn ويضاف 6 نقاط ضغط | Respawn volumes لكل جزيرة وتسجيل السبب |

## 6. الشبكات والسلطة والمزامنة

النموذج المستهدف Host-Authoritative Listen Server لجلسات 1–4 لاعبين. ENet يبقى ناقلاً للاختبار المحلي. PC التجاري يستخدم Steam Lobby للاكتشاف والانضمام، وطبقة Steam Networking للنقل بعد Spike تقني واختبارات NAT/relay.

### 6.1 من Prototype إلى هدف الإطلاق

| الموضوع | نموذج Prototype | الهدف قبل الإطلاق |
|---|---|---|
| حركة العميل | يرسل العميل موضع/زاوية ويفحصها المضيف تقريبياً | Input Intent/Sequence؛ المضيف يحاكي ويصحح |
| حالة المهمة | المضيف يحسب Storm/Anchors/Events ويرسل Snapshot | Host Authority مع نسخة حالة مرقمة |
| الفيزياء | تجربة دفع أجسام محلية وبعض آثار الرياح | المضيف يملك الأجسام المهمة ويرسل Snapshot/Impulse محدوداً |
| التركيبات والأحداث | المضيف يحسب النتيجة ويرسلها | Event ID وSequence وIdempotency |
| الجلسة | ENet Host/Join عبر LAN | Steam Lobby + Steam Networking adapter |

### 6.2 القنوات المقترحة

| القناة | الرسالة | النمط | السبب |
|---:|---|---|---|
| 0 | Session Control / Join / Leave / Mission Start | Reliable | أحداث لا يجوز فقدها |
| 1 | Player Input Intent / Sequence | Unreliable Ordered | الأحدث أهم من القديم |
| 2 | Mission Events / Tool Result / Combo / Rescue | Reliable | تؤثر في حالة المهمة |
| 3 | Player Snapshot / Cosmetic Events | Unreliable Ordered | تحديث مرئي متكرر |

الترددات الأولية: إدخال 20–30Hz حسب الاختبار، لقطات لاعب 10–15Hz مع Interpolation، وحالة المهمة عند تغيرها أو Snapshot مخفف 4–5Hz. لا تعد هذه القيم معياراً نهائياً قبل قياس Packet Loss وJitter.

### 6.3 Steam Adapter

- ILobbyProvider: Create, Search, Join, Leave, Invite, MemberChanged.
- INetworkTransport: Connect, Disconnect, Send, Receive, PeerStateChanged.
- SessionService ينسق الجلسة ولا يعتمد مباشرة على Steam.
- لا تخزن Steam Auth Tickets أو مفاتيح سرية في المستودع أو APK.
- Host Migration خارج أول إصدار تجاري؛ انقطاع المضيف ينهي الجلسة برسالة واضحة ويحفظ آخر تقدم محلي مؤكد.

## 7. البيانات والحفظ

| الكيان | الحقول المهمة | السلطة/الحفظ |
|---|---|---|
| ProfileSave | schema_version, locale, settings, cosmetics, lifetime_stats | محلي |
| ShipProgress | unlocked_modules, upgrade_levels, cosmetic_slots | حفظ محلي وفق نمط اللعب |
| MissionResult | mission_id, island_seed, content_version, result, rewards, duration | بعد نتيجة مؤكدة فقط |
| CrewRoleState | role_id, ability_charges, cooldown_end | حالة جلسة مؤقتة |
| IncidentEvent | event_id, type, actor, target, timestamp, magnitude, tags | سجل محدود للجولة |

- استخدام schema_version وMigration Functions.
- الكتابة الذرية عبر ملف مؤقت ثم الاستبدال بعد نجاح الكتابة.
- نسخة احتياطية واحدة على الأقل من آخر ملف صالح.
- عدم حفظ نتائج لم يستلمها المضيف كحالة نهائية.
- Steam Cloud بعد استقرار الهوية ومزامنة Windows؛ لا تلزم Android QA.

## 8. الأمن والتحقق

- كل مدخل شبكة غير موثوق حتى يتحقق المضيف منه.
- Tool/Role/Event/Upgrade IDs ضمن Allowlist.
- التحقق من Peer ID ومعدل RPC وCooldown والموقع والمدى والمرحلة.
- Sequence Numbers لتجاهل الرسائل المكررة أو القديمة.
- لا يستطيع العميل تحديد Storm Pressure أو Anchor Progress أو Rewards أو Mission Success.
- حصر معدل الرسائل وأحجام الحزم وبيانات النصوص.
- لا يستخدم ENet LAN كخدمة إنترنت عامة؛ يلزم Steam Networking ومراجعة أمنية قبل Online.

## 9. ميزانية الأداء والاختبار

| المؤشر | هدف أولي | القياس |
|---|---|---|
| Windows PC | 60 FPS عند 1080p على جهاز مرجعي | Frame Time وGPU/CPU profiling |
| Android QA | 30 FPS على الهاتف المرجعي الفعلي | حرارة/ذاكرة/Frame Time بعد 15 دقيقة |
| Network | 4 لاعبين على LAN ثم Steam test | Ping/Jitter/Loss وإعادة الاتصال |
| Physics | عدد قليل من RigidBody ذات أثر مهم | Profiler مع Wind Gust |
| Load | ظهور القائمة قبل بناء العالم | وقت أول إطار ووقت بدء المهمة |

### 9.1 طبقات الاختبار

| الطبقة | النطاق | شرط النجاح |
|---|---|---|
| Unit | GameRules, Combo, Storm, Seed, Upgrade Costs | حالات حتمية وحدية |
| Scene/Smoke | Boot, Menu, Loading, Island load/unload | لا Parse/Runtime errors ولا شاشة زرقاء فارغة |
| Gameplay Integration | Anchor + Tool + Event + Extraction | لا Soft-lock؛ المضيف يحسب النتيجة |
| Network Integration | Host + 1/2/3 clients وانقطاع متعمد | حالة مرجعية متطابقة |
| Cross-platform | Android QA إلى Windows host | اللمس والكاميرا والأدوات تعمل |
| Soak/Performance | جلسات من 60 إلى 120 دقيقة | لا Crash أو تلف حفظ أو تسرب ذاكرة ظاهر |

## 10. خطة التنفيذ الفعلية

| المرحلة | حزم العمل | المخرجات | بوابة الانتقال |
|---|---|---|---|
| P0 — Stabilize V0.2 | تقسيم main.gd، تثبيت Combo/Event/Rescue، اختبارات الشبكة | خدمات مستقلة واختبارات رجوع | لا تراجع في القائمة أو المهمة |
| V0.3 — Islands | IslandDefinition، BiomeDefinition، Chunk Connector، seeded layout | 3 جزر مختلفة قابلة للإكمال | 10 Seeds لكل جزيرة دون تخطيط غير قابل للوصول |
| V0.4 — Roles | Role Resources، Ability Controller، Solo fallback | 4 تخصصات قابلة للتبديل | إكمال المهمة بكل تخصص وSolo |
| V0.5 — Airship | Hub scenes، progression schema، upgrades، migrations | سفينة وتقدم محفوظ | اختبار تلف/ترقية/حفظ قديم |
| V0.6 — World Events | Event Director، Boss state machine، telegraphs | حدث عالمي واحد كامل | 1–4 لاعبين دون تجاوز الأداء |
| V0.7 — Social | Steam lobby/invite، banners/emotes، weekly seed، incident export | جلسات أصدقاء وتحدي أسبوعي | اختبار الدعوة والانضمام والخروج والخصوصية |
| Release Candidate | Steam hardening، إزالة QA paths، store build | Windows RC | لا عيوب حرجة وموافقة اختبار الشبكة والأداء والحفظ |

### 10.1 Definition of Done

- لكل نظام ملف/وحدة بمسؤولية واحدة.
- بيانات قابلة للتعديل مع قيم افتراضية موثقة.
- Unit أو Integration test للنجاح والفشل والحالات الحدية.
- واجهة عربية RTL وإنجليزية LTR دون قص أو تداخل.
- دعم Solo وLAN host/client حسب نطاق الإصدار.
- قياس الأداء على جهاز الهدف وتسجيل الجهاز والنتيجة.
- تحديث GDD/TDD/README وسجل التغييرات.

## 11. مراجع تقنية رسمية

- Godot 4.7 — High-level Multiplayer: https://docs.godotengine.org/en/4.7/tutorials/networking/high_level_multiplayer.html
- Godot 4.7 — CharacterBody3D: https://docs.godotengine.org/en/4.7/classes/class_characterbody3d.html
- Steamworks — Matchmaking & Lobbies: https://partner.steamgames.com/doc/features/multiplayer/matchmaking


## Implementation Snapshot — V0.3.0 QA Branch

The current code maps parts of the target architecture as follows:

| Implemented code | Responsibility |
|---|---|
| scripts/main.gd | Current mission orchestration, Flight Deck and hub UI, weather tools, objective/extraction flow, host-side state and report |
| scripts/content/island_director.gd | Three deterministic biome set-dressing builders and per-biome objective definitions |
| scripts/sky_colossus_controller.gd | Four-phase Colossus state machine, three tool tethers and serializable state snapshot |
| scripts/progression_service.gd | Local versioned profile, backups, rewards, XP, currency, upgrades, crew identity and weekly seeds |
| scripts/airship_model.gd | Procedural airship geometry, walkable deck/ramp collision and animated propulsion |
| scripts/audio_service.gd | Offline procedural WAV generation and bounded audio player pool |
| scripts/network_service.gd | ENet LAN QA transport |
| tests/ | Rules, startup UI, airship, biome/progression, boss, hub and audio test coverage |

### Current mission objective sequence

1. Select one biome and crew role from the Flight Deck.
2. Stabilize the three matching Weather Anchors.
3. Activate the biome-specific objective using its required weather tool.
4. Defeat the Sky Colossus by stabilizing Wind, Rain and Lightning tethers when the encounter is active.
5. Extract at the island pad or an active Pilot beacon.
6. Award local mission rewards, update progression and save the Incident Report.

### Explicit production gaps

- The airship is procedural runtime geometry. The owner-approved reference image is documented, but a final exported GLB/FBX with authored UVs, PBR textures, LODs and optimized collision has not been integrated.
- The ship deck is walkable and station interactions exist; the complete interior is not yet a set of separately partitioned, fully authored rooms.
- ENet remains trusted-LAN QA only. Steamworks identity/lobby/invite and Steam Networking transport are not implemented.
- Host-authoritative physics reconciliation, adversarial RPC validation, rate limits, packet loss/jitter testing and 1–4 player soak are not production-certified.
- Audio effects are procedurally generated SFX; final soundtrack, voice, authored sound design and accessibility mix review remain.
- Physical Android/Windows profiling, thermal testing, localization and release certification remain gates.
