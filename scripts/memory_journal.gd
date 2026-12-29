extends Control
## Animated Memory Journal (دفترچه خاطرات) with Persian RTL layout & Three-Font Typography.
## - Marhey: Journal title, section headings, entry titles
## - Sahel:  Category tabs, list items, stats, controls
## - Gandom: Poetic memories, evidence notes, ability lore, enemy descriptions
## Supports both Chapter 01 (emerald & gold) and Chapter 02 (silver & lavender with delicate golden highlights).

signal closed

const JOURNAL_ENTRIES := [
	{
		"id": "mem_1",
		"chapter": 1,
		"type": "memory",
		"number": "خاطره ۰۱",
		"title": "آغوش گرم مادر",
		"region": "آبشارهای فیروزه‌ای",
		"image": "res://assets/textures/memory_mother_comfort.png",
		"body": "در پسِ پرده‌ی نقره‌ای آبشار، سایه‌ای گرم کنار لومی کوچک زانو می‌زند. مادرش اشک را از گونه‌ی او پاک می‌کند و گردنبند طلایی را به گردنش می‌بندد.\n\n«از سکوت نترس، نورِ کوچک من. حتی وقتی جنگل به خواب می‌رود، گرمای من همیشه تو را به خانه هدایت خواهد کرد.»",
		"locked_hint": "این خاطره در پسِ پرده‌ی آبشارهای فیروزه‌ای پنهان شده است...",
	},
	{
		"id": "mem_2",
		"chapter": 1,
		"type": "memory",
		"number": "خاطره ۰۲",
		"title": "درس پرواز پدر",
		"region": "جنگل سایه‌ها",
		"image": "res://assets/textures/memory_father_wings.png",
		"body": "نور آفتاب از میان تنه‌ی توخالی درخت کهن می‌تابد و روحی بلندقامت و مهربان مقابل لومی زانو می‌زند. پدرش دست‌های کوچک او را می‌گیرد و بال‌های شیشه‌ای شفافش را در نسیم می‌گشاید.\n\n«به بادِ آرام اعتماد کن، جرقه‌ی کوچک. نورِ تو سبک‌تر از هر سایه‌ای است که این جنگل می‌تواند بیافریند.»",
		"locked_hint": "این خاطره در دل درخت کهنِ توخالی در جنگل سایه‌ها نهفته است...",
	},
	{
		"id": "mem_3",
		"chapter": 1,
		"type": "memory",
		"number": "خاطره ۰۳",
		"title": "آخرین شامگاه آرام",
		"region": "غار بازتاب کریستال",
		"image": "res://assets/textures/memory_parents_evening.png",
		"body": "نور فانوس ایوان خزه‌پوش را گرم می‌کند و غروب بنفش و طلایی بر مه جنگل می‌نشیند. لومی میان مادر و پدرش آرمیده است و کرم‌های شب‌تاب بر فراز برکه‌ی آرام می‌رقصند.\n\n«هرچقدر هم شب طولانی شود، نورِ کوچک من، عشق ما همیشه فانوسی است که تو را به خانه می‌رساند.»",
		"locked_hint": "این خاطره در درخشش بنفش غار بازتاب کریستال منتظر است...",
	},
	{
		"id": "evidence_01",
		"chapter": 1,
		"type": "evidence",
		"number": "مدرک ۰۱",
		"title": "گردنبند شکسته مادر",
		"region": "قلب درخت خاطرات",
		"image": "res://assets/textures/broken_necklace_closeup.png",
		"body": "آویز طلایی شکسته‌ای که در دل ریشه‌های درخت کهن خاطرات مدفون شده بود. بر سطح آن نماد هلال ماه با سه خط عمودی حک شده است.\n\n«این گردنبند مادرم است... اما چرا اینجا افتاده است؟»\n\nکشف این مدرک مسیر فصل دوم را گشوده است.",
		"locked_hint": "در اعماق قلب درخت خاطرات، درخشش طلایی ضعیفی در انتظار کشف شدن است...",
	},
	{
		"id": "ch2_mem_1",
		"chapter": 2,
		"type": "memory",
		"number": "خاطره ۰۴",
		"title": "تاج‌های گل کنار کلبه",
		"region": "باغ‌های نورِ شبنم",
		"image": "res://assets/textures/memory_ch02_flower_crowns.png",
		"body": "کنار کلبه‌ی کوچکمان روی چمنِ آفتاب‌خورده نشسته بودیم و با شکوفه‌های وحشی و اسطوخودوس تاج گل می‌بافتیم.\n\n«مادرم تاج گل را روی موهای سفیدم گذاشت، لبخند زد و گفت: هر گل، یادگاری از مهربانیِ توست، لومی...»",
		"locked_hint": "این خاطره در پسِ پرده‌ی آبشار نقره‌ای باغ‌های نورِ شبنم پنهان شده است...",
	},
	{
		"id": "ch2_mem_2",
		"chapter": 2,
		"type": "memory",
		"number": "خاطره ۰۵",
		"title": "گره‌ی ناگسستنی پدر",
		"region": "تاجِ آویزان",
		"image": "res://assets/textures/memory_ch02_eternal_knot.png",
		"body": "در کلبه‌ی چوبیِ متروک بر فراز تاجِ آویزان، دست‌های گرم پدر دست‌های کوچک لومی را می‌گیرد و رشته‌ای طلایی-نقره‌ای را با گره‌ای ظریف می‌بندد.\n\n«ببین لومی، اگر رشته را این‌گونه گره بزنی، هیچ باد و هیچ فراموشی هرگز آن را باز نخواهد کرد... این گره را در دلت نگه دار.»",
		"locked_hint": "این خاطره درون کلبه‌ی درختیِ متروک در مسیرهای پنهان بالای تاجِ آویزان نهفته است...",
	},
	{
		"id": "ch2_mem_3",
		"chapter": 2,
		"type": "memory",
		"number": "خاطره ۰۶",
		"title": "لالایی مهدِ متروک",
		"region": "مهدِ متروک",
		"image": "res://assets/textures/memory_ch02_nursery_lullaby.png",
		"body": "درون درختان کهنِ توخالیِ مهدِ متروک، گهواره‌های چوبی و جعبه‌موسیقی‌های قدیمی هنوز پژواکِ لالاییِ مادران را در خود نگه داشته‌اند. با آرام شدن «بافنده‌ی خاموش»، تارهای تاریک به پروانه‌های نور بدل شدند.\n\n«هیچ کودکی در این جنگل تنها نمی‌ماند؛ تا وقتی نوری برای به یاد آوردن می‌تابد.»",
		"locked_hint": "این خاطره نزد «بافنده‌ی خاموش» در ژرفای مهدِ متروک در بند افتاده است...",
	},
	{
		"id": "ch2_mem_4",
		"chapter": 2,
		"type": "memory",
		"number": "خاطره ۰۷",
		"title": "پیله‌های ابریشمِ مهتاب",
		"region": "غارهای ابریشم مهتابی",
		"image": "res://assets/textures/memory_ch02_silver_loom.png",
		"body": "در ژرفای غارهای ابریشمین، ارواحِ سرگردان درون پیله‌های نقره‌ای به دام افتاده‌اند؛ آراخنا خاطراتشان را در تارهایش می‌تند تا شاید میان آن‌ها ردی از فرزندِ گمشده‌اش بیابد.\n\n«اندوهی که رها نشود، حتی عشق را به زندانی از ابریشم بدل می‌کند.»",
		"locked_hint": "این خاطره در طاقچه‌ای پنهان درون غارهای ابریشم مهتابی نهفته است...",
	},
	{
		"id": "ch2_mem_5",
		"chapter": 2,
		"type": "memory",
		"number": "خاطره ۰۸",
		"title": "حلقه‌های اسطرلاب کهن",
		"region": "رصدخانه‌ی نقره‌ای",
		"image": "res://assets/textures/memory_ch02_silver_loom.png",
		"body": "زیر گنبدِ شکسته‌ی رصدخانه، حلقه‌های برنزی و نقره‌ای هنوز به دورِ یک نشانِ کهن می‌چرخند؛ همان هلال ماه و سه خطی که بر گردنبندِ شکسته‌ی لومی نقش بسته است.\n\n«حتی در طولانی‌ترین شب، پیوندی هست که هیچ تارِ فراموشی توانِ گسستنش را ندارد.»",
		"locked_hint": "این خاطره در بلندی‌های رصدخانه‌ی نقره‌ای در انتظار است...",
	},
	{
		"id": "ch2_mem_6",
		"chapter": 2,
		"type": "memory",
		"number": "خاطره ۰۹",
		"title": "شوالیه‌ی تارهای سیاه",
		"region": "شوالیه‌ی سقوط‌کرده",
		"image": "res://assets/textures/memory_ch02_fallen_knight.png",
		"body": "در میدان نبردی فراموش‌شده میان درختان عظیمِ ابریشم‌پوش، شوالیه‌ی بلندقامت پس از گسستن سه لنگرِ تارهای سیاه زانو زد و حقیقتی تازه از گذشته‌ی پدر لومی را بر زبان آورد.\n\n«پدرت هم زمانی این نشان را بر دست داشت... اما او تنها نگهبان دروازه نبود.»",
		"locked_hint": "این خاطره پس از رهاسازی «شوالیه‌ی تارهای سیاه» در میدان نبردِ معلق آشکار می‌شود...",
	},
	{
		"id": "broken_silver_seal",
		"chapter": 2,
		"type": "evidence",
		"number": "نشانِ کلیدی",
		"title": "مهر نقره‌ای شکسته",
		"region": "شوالیه‌ی سقوط‌کرده",
		"image": "res://assets/textures/relic_broken_silver_seal.png",
		"body": "مُهر نقره‌ای شکسته‌ای که «شوالیه‌ی تارهای سیاه» پس از رهاسازی و زانو زدن به لومی سپرد. بر سطح آن همان نشانِ هلال ماه و سه خط عمودی حک شده است؛ گواهی بر اینکه پدر لومی تنها نگهبان دروازه نبود.",
		"locked_hint": "یادگاری نقره‌ای که نزد شوالیه‌ی سقوط‌کرده در میان تارهای سیاه باقی مانده است...",
	},
	{
		"id": "ch2_mem_7",
		"chapter": 2,
		"type": "memory",
		"number": "خاطره ۱۰",
		"title": "تاج کوچک گل‌های نقره‌ای",
		"region": "خاطراتِ ملکه",
		"image": "res://assets/textures/memory_ch02_silver_flower_crown.png",
		"body": "تاجی کوچک و رهاشده از گل‌های نقره‌ای در دره‌ی آرامِ خاطراتِ ملکه. آراخنا روزگاری حافظِ ارواحِ سرگردان جنگل بود و در آرامش با دختر کوچکش زندگی می‌کرد؛ اما پس از از دست دادن فرزندش، قرن‌ها خاطراتِ دیگر ارواح را گرد آورد تا شاید صدای دخترش را دوباره به یاد بیاورد.\n\n«شاید اونم فقط دلش برای یکی تنگ شده...»",
		"locked_hint": "در دره‌ی آرام و اندوهگین «خاطراتِ ملکه»، تاجی کوچک از گل‌های نقره‌ای در انتظار کشف شدن است...",
	},
	{
		"id": "evidence_02",
		"chapter": 2,
		"key": "Evidence 02 — The Stranger's Ring",
		"type": "evidence",
		"number": "مدرک ۰۲",
		"title": "سرنخ دوم؛ انگشتر مرد ناشناس",
		"region": "کاخِ تارهای نقره‌ای",
		"image": "res://assets/textures/evidence_02_strangers_ring.png",
		"body": "مردی در شب حادثه با پدرم صحبت می‌کرد.\nروی انگشترش همان نشانی بود که روی گردنبند\nمادرم پیدا کردم. او از دروازه‌ای حرف می‌زد\nکه پدرم حاضر نبود آن را باز کند.",
		"locked_hint": "در کاخِ تارهای نقره‌ای، میان خاطراتِ آزادشده، قطعه‌ای طلایی و آشنا در انتظار کشف شدن است...",
	},
]

const ABILITY_ENTRIES := [
	{
		"ids": ["spirit_thread", "silver_grapple"],
		"chapter": 2,
		"badge": "توانایی فصل دوم  •  کلید F",
		"title": "رشته‌ی روح",
		"region": "تاجِ آویزان",
		"body": "تاری لطیف و درخشان از نور روحانی که از دست لومی به سوی قلاب‌های نقره‌ای، شاخه‌های آویزان و سازوکارهای کهن کشیده می‌شود.\n\nبا «رشته‌ی روح» می‌توان بر فراز پرتگاه‌های مهتابی تاب خورد، پیله‌های اسیر را گشود و در نبرد با دشمنانِ ابریشمین به سرعت جاخالی داد.",
		"locked_hint": "در بلندی‌های «تاجِ آویزان»، محرابی نقره‌ای در انتظار بیدار شدن این توانایی است...",
	},
	{
		"ids": ["memory_vision", "resonance_pulse"],
		"chapter": 2,
		"badge": "توانایی فصل دوم  •  کلید V",
		"title": "بینش خاطره",
		"region": "دریاچه‌ی آینه",
		"body": "نگاه لومی از پرده‌ی فراموشی عبور می‌کند و جهان را در هاله‌ای از نقره، لاجورد و طلای کهن می‌بیند.\n\n«بینش خاطره» سکوهای نامرئی، درهای پنهان، پژواک‌های اسیر و نقطه‌ضعف‌های زره‌های ابریشم سیاه را آشکار می‌سازد.",
		"locked_hint": "کنار آب‌های آرام «دریاچه‌ی آینه»، بازتاب مهتاب این بینش را به لومی هدیه می‌دهد...",
	},
	{
		"ids": ["silver_reflection", "moonlit_phase"],
		"chapter": 2,
		"badge": "توانایی فصل دوم  •  کلید L / G",
		"title": "بازتاب نقره‌ای",
		"region": "رصدخانه‌ی نقره‌ای",
		"body": "آینه‌ای سبک و کریستالی از نور مهتاب که پرتابه‌های تاریک و نیزه‌های ابریشمین را با زمان‌بندی دقیق به سوی دشمن بازمی‌تاباند.\n\n«بازتاب نقره‌ای» سپرِ ابریشمِ سیاهِ نگهبانان را درهم می‌شکند و در نبرد نهایی برابر آراخنا نقشی سرنوشت‌ساز دارد.",
		"locked_hint": "در میان عدسی‌های درخشان «رصدخانه‌ی نقره‌ای»، نور ماه این هنر را بیدار می‌کند...",
	},
	{
		"ids": ["double_jump", "glide"],
		"chapter": 1,
		"badge": "توانایی فصل اول  •  Space",
		"title": "پرش دوگانه و پرواز آرام",
		"region": "جنگل ارواح فراموش‌شده",
		"body": "بال‌های شیشه‌ای شفاف لومی با بازتابی رنگین‌کمانی در هوا گشوده می‌شوند؛ او می‌تواند پرشی دوم در آسمان بزند و بر جریان‌های باد و مه به‌آرامی سر بخورد.",
		"locked_hint": "در آغاز سفر در فصل اول بیدار می‌شود.",
	},
	{
		"ids": ["light_burst", "spirit_orb", "light_blade"],
		"chapter": 1,
		"badge": "توانایی فصل اول  •  J / K / X",
		"title": "انفجار نور و تیغه‌ی روشنایی",
		"region": "جنگل ارواح فراموش‌شده",
		"body": "نور درونی لومی به شکل گوی‌های روحانی، تیغه‌ی نورانی و موج درخشش آزاد می‌شود تا سایه‌های پریشان را آرام سازد و به پروانه‌های طلایی بدل کند.",
		"locked_hint": "در مسیر فصل اول و محراب‌های روشنایی بیدار می‌شود.",
	},
	{
		"ids": ["divine_shield", "spirit_dash", "mothers_embrace"],
		"chapter": 1,
		"badge": "توانایی فصل اول  •  Shift / R",
		"title": "جهش روح و آغوش مادر",
		"region": "درخت خاطرات",
		"body": "جهشی شتابان در هوا برای گریز از خطر و سپری گرم از یاد مادر که در لحظه‌های بحرانی لومی را از تاریکی در امان می‌دارد.",
		"locked_hint": "در ژرفای فصل اول بیدار می‌شود.",
	},
]

const CH2_ENEMY_ENTRIES := [
	{
		"id": "enemy_silk_mite",
		"badge": "دشمن ۰۱  •  باغ تارهای نقره‌ای",
		"title": "کنه ابریشمی",
		"region": "گذرگاه خاموش و باغ‌های نورِ شبنم",
		"body": "موجودات کوچک و چابکی که از تارهای آلوده‌ی باغ زاده شده‌اند. پیش از حمله لحظه‌ای به عقب خم می‌شوند و با جهشی قوسی به سوی لومی می‌پرند.\n\nراهکار: هنگام درخشش حلقه‌ی هشدار به کنار بجهید یا با گوی روحانی پیش از فرود آرامشان کنید.",
	},
	{
		"id": "enemy_loom_weaver",
		"badge": "دشمن ۰۲  •  باغ تارهای نقره‌ای",
		"title": "بافنده تاریک",
		"region": "تاجِ آویزان و مهدِ متروک",
		"body": "سایه‌هایی بلندقامت و عنکبوت‌وش که از فاصله‌ی دور تیرهای ابریشمِ بنفش و نقره‌ای شلیک می‌کنند و پیله‌های تاریک را نگهبانی می‌دهند.\n\nراهکار: تیرهایشان را با «بازتاب نقره‌ای» به خودشان برگردانید یا با «رشته‌ی روح» فاصله را ببندید.",
	},
	{
		"id": "enemy_mist_stalker",
		"badge": "دشمن ۰۳  •  باغ تارهای نقره‌ای",
		"title": "شکارچی مه",
		"region": "دریاچه‌ی آینه و جنگل صداهای گمشده",
		"body": "شکارچیان شبح‌گونه‌ای که در مهِ نقره‌ای نیمه‌شفاف می‌شوند و میان تارهای معلق با سرعتی شگفت‌انگیز جهش می‌کنند.\n\nراهکار: «بینش خاطره» سایه‌ی واقعی آن‌ها را در مه آشکار می‌سازد و جهششان را قابل پیش‌بینی می‌کند.",
	},
	{
		"id": "enemy_bell_mimic",
		"badge": "دشمن ۰۴  •  باغ تارهای نقره‌ای",
		"title": "تقلیدگر زنگوله",
		"region": "کلیسای غرق‌شده و رصدخانه‌ی نقره‌ای",
		"body": "ارواحی آرام که خود را به شکل زنگوله‌های نقره‌ای آویزان پنهان می‌کنند و هنگام نزدیک شدن لومی، موجی صوتی و حلقوی در اطراف خود می‌پراکنند.\n\nراهکار: با ضربه‌ی از راه دور بیدارشان کنید و پیش از طنین موج صوتی، فاصله بگیرید.",
	},
	{
		"id": "enemy_thorn_sentinel",
		"badge": "دشمن ۰۵  •  باغ تارهای نقره‌ای",
		"title": "نگهبان خار نقره‌ای و بیوه‌سیاه",
		"region": "هزارتوی ابریشم سیاه و کاخِ تارهای نقره‌ای",
		"body": "نگهبانانی سنگین‌زره پوشیده در ابریشم سیاه و خارهای نقره‌ای که در برابر ضربات عادی مقاومت بالایی دارند و نیزه‌های سایه پرتاب می‌کنند.\n\nراهکار: با «بینش خاطره»، «انفجار نور» یا «بازتاب نقره‌ای» زره ابریشم سیاهشان را بشکنید تا آسیب‌پذیر شوند.",
	},
	{
		"id": "enemy_pale_wisp",
		"badge": "دشمن ۰۶  •  باغ تارهای نقره‌ای",
		"title": "شبح رنگ‌پریده و بیدِ توخالی",
		"region": "باغ‌های مهتابی و خاطراتِ ملکه",
		"body": "فانوس‌شبح‌ها و بیدهای شبانه‌ای که با بال‌هایی پوشیده از غبار بنفش-نقره‌ای در هوا شناورند و گوی‌های کند اما ردیاب به سوی لومی رها می‌کنند.\n\nراهکار: گوی‌هایشان را با «بازتاب نقره‌ای» دفع کنید و با پرش دوگانه و تیغه‌ی نور آرامشان سازید.",
	},
]

const HIDDEN_REGION_ENTRIES := [
	# Chapter 02 (15+ hidden regions)
	{"id": "ch2_secret_1", "chapter": 2, "title": "تاقچه‌ی شبنم ماه", "region": "گذرگاه خاموش", "desc": "پناهگاهی خاموش میان تارهای نقره‌ای آغازین."},
	{"id": "ch2_secret_2", "chapter": 2, "title": "پناهگاه پشت آبشار نقره‌ای", "region": "باغ‌های نورِ شبنم", "desc": "مسیر پنهانی در پسِ پرده‌ی آبشارِ نقره‌ای."},
	{"id": "ch2_secret_3", "chapter": 2, "title": "خلوتگاه تاج‌های گل", "region": "باغ‌های نورِ شبنم", "desc": "گوشه‌ای پنهان پشت آبشار نقره‌ای که خاطره‌ای گرم در آن می‌درخشد."},
	{"id": "ch2_secret_4", "chapter": 2, "title": "کلبه‌ی درختیِ متروک", "region": "تاجِ آویزان", "desc": "کلبه‌ای چوبی و آرام در بلندترین شاخسارِ تاجِ آویزان."},
	{"id": "ch2_secret_5", "chapter": 2, "title": "طاقچه‌ی گهواره‌های خاموش", "region": "مهدِ متروک", "desc": "گوشه‌ای آرام در بلندای درختِ توخالی مهد."},
	{"id": "ch2_secret_6", "chapter": 2, "title": "خلوتگاه جعبه‌موسیقی", "region": "مهدِ متروک", "desc": "پناهگاهی پر از کتاب‌های خاک‌گرفته و نور فانوس."},
	{"id": "ch2_secret_7", "chapter": 2, "title": "تاقچه‌ی انعکاس ماه", "region": "دریاچه‌ی آینه", "desc": "پناهگاهی در بلندای دریاچه که با هدایت روحِ آینه‌ای پدیدار می‌شود."},
	{"id": "ch2_secret_8", "chapter": 2, "title": "مناره‌ی بازتاب مهتاب", "region": "دریاچه‌ی آینه", "desc": "بلندترین جزیره‌ی معلق بر فراز دریاچه‌ی آینه."},
	{"id": "ch2_secret_9", "chapter": 2, "title": "اتاق پنهان پنجره‌ی شکسته", "region": "کلیسای غرق‌شده", "desc": "تالاری مرتفع که با بالا آوردن آب و سکوهای شناور به دست می‌آید."},
	{"id": "ch2_secret_10", "chapter": 2, "title": "خلوتگاه پرده‌های ابریشمین", "region": "کلیسای غرق‌شده", "desc": "پشت دیواره‌ی نقره‌ای در بلندای شبستان کلیسا."},
	{"id": "ch2_secret_11", "chapter": 2, "title": "تالار پنهان نجواها", "region": "جنگل صداهای گمشده", "desc": "گوشه‌ای آرام در گودالِ مه‌آلود که خاطراتی از گذشته در آن زمزمه می‌کنند."},
	{"id": "ch2_secret_12", "chapter": 2, "title": "تالار پنهان ستاره‌نگار", "region": "رصدخانه‌ی نقره‌ای", "desc": "اتاقی مخفی در بلندای شاخه‌های درخت نقره‌ای رصدخانه."},
	{"id": "ch2_secret_13", "chapter": 2, "title": "محراب پنهانِ هزارتو", "region": "هزارتوی ابریشم سیاه", "desc": "پناهگاهی خاموش و درخشان در بلندای تاجِ ابریشم سیاه."},
	{"id": "ch2_secret_labyrinth_crypt", "chapter": 2, "title": "سرداب ریشه‌های سیاه", "region": "هزارتوی ابریشم سیاه", "desc": "محرابی پنهان در ژرفای هزارتو که با بینش خاطره آشکار می‌شود."},
	{"id": "ch2_secret_14", "chapter": 2, "title": "یادگارِ سپرهای شکسته", "region": "شوالیه‌ی سقوط‌کرده", "desc": "تاقچه‌ای بلند میان درختان ابریشم‌پوش با زره و شمشیرهای سفید کهن."},
	{"id": "ch2_secret_15", "chapter": 2, "title": "خلوتگاه آینه‌ی مه", "region": "خاطراتِ ملکه", "desc": "واپسین خلوتگاه آرام پیش از کاخِ تارهای نقره‌ای."},
	# Chapter 01 (8 hidden regions)
	{"id": "secret_1", "chapter": 1, "title": "تاقچه‌ی ریشه‌های خزه‌پوش", "region": "بیداری", "desc": "خلوتگاهی کوچک میان ریشه‌های آغازین جنگل."},
	{"id": "secret_2", "chapter": 1, "title": "پشت آبشار دوقلو", "region": "آبشارهای فیروزه‌ای", "desc": "غاری درخشان در پسِ پرده‌ی آبشارهای فیروزه‌ای."},
	{"id": "secret_3", "chapter": 1, "title": "تاج هاگ‌های درخشان", "region": "باغ‌های درخشان", "desc": "سکوهای مرتفع میان قارچ‌های نورانی."},
	{"id": "secret_4", "chapter": 1, "title": "آشیانه‌ی زیرین دره", "region": "جنگل سایه‌ها", "desc": "پناهگاهی مخفی زیر سایه‌سار درختان تاریک."},
	{"id": "secret_5", "chapter": 1, "title": "تاقچه‌ی ریشه‌های آویزان", "region": "دره‌ی ریشه‌های آویزان", "desc": "گوشه‌ای پنهان بر فراز جزایر معلق."},
	{"id": "secret_6", "chapter": 1, "title": "تالار بلورین غرق‌شده", "region": "غار بازتاب کریستال", "desc": "غاری آرام با بازتاب‌های بنفش در زیر آب."},
	{"id": "secret_7", "chapter": 1, "title": "نشیمن شاخه‌ی طلایی", "region": "درخت خاطرات", "desc": "شاخه‌ای بلند و نورانی در تاج درخت کهن."},
	{"id": "secret_8", "chapter": 1, "title": "چشم‌انداز روح کهن", "region": "قلب درخت خاطرات", "desc": "واپسین نقطه‌ی مرتفع مشرف به جنگل ارواح."},
]

enum JournalTab {
	MEMORIES = 0,
	ABILITIES = 1,
	ENEMIES = 2,
	HIDDEN = 3,
	PROGRESS = 4,
}

var _is_open: bool = false
var _active_tab: int = JournalTab.MEMORIES
var _selected_index: int = 0
var _is_touch: bool = false
var _current_ch2_theme: bool = false

var _backdrop: ColorRect
var _book_card: PanelContainer
var _list_panel: PanelContainer
var _page_panel: PanelContainer
var _divider: ColorRect
var _close_btn: Button
var _summary_label: Label
var _tab_buttons: Array[Button] = []
var _list_vb: VBoxContainer
var _entry_buttons: Array[Button] = []
var _active_items: Array[Dictionary] = []

var _page_content: VBoxContainer
var _page_badge: Label
var _page_title: Label
var _page_region: Label
var _page_image_frame: PanelContainer
var _page_image: TextureRect
var _page_locked_box: PanelContainer
var _page_locked_label: Label
var _page_body: Label

var _open_tween: Tween
var _page_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_is_touch = DisplayServer.is_touchscreen_available()
	visible = false
	_build_ui()


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.008, 0.035, 0.05, 0.80)
	add_child(_backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_child(center)

	_book_card = PanelContainer.new()
	UIThemeHelper.apply_rtl(_book_card)
	_book_card.custom_minimum_size = Vector2(980 if not _is_touch else 910, 585)
	center.add_child(_book_card)

	var root_vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(root_vb)
	root_vb.add_theme_constant_override("separation", 12)
	_book_card.add_child(root_vb)

	# Header bar (RTL: title on right, close button on left)
	var header := HBoxContainer.new()
	UIThemeHelper.apply_rtl(header)
	header.add_theme_constant_override("separation", 16)
	root_vb.add_child(header)

	var title_vb := VBoxContainer.new()
	UIThemeHelper.apply_rtl(title_vb)
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 3)
	header.add_child(title_vb)

	var header_title := Label.new()
	header_title.text = "دفترچه خاطرات"
	UIThemeHelper.style_marhey_title(header_title, 33 if _is_touch else 29, true, HORIZONTAL_ALIGNMENT_RIGHT)
	title_vb.add_child(header_title)

	_summary_label = Label.new()
	UIThemeHelper.apply_rtl(_summary_label)
	_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_summary_label.add_theme_font_override("font", UIThemeHelper.get_sahel_regular())
	_summary_label.add_theme_font_size_override("font_size", 16 if _is_touch else 13)
	_summary_label.add_theme_color_override("font_color", UIThemeHelper.COLOR_CYAN_SOFT)
	title_vb.add_child(_summary_label)

	_close_btn = Button.new()
	_close_btn.text = "بستن"
	_close_btn.custom_minimum_size = Vector2(120 if _is_touch else 96, 56 if _is_touch else 38)
	_close_btn.pressed.connect(close_journal)
	header.add_child(_close_btn)

	# Category tabs (Sahel RTL)
	var tab_hb := HBoxContainer.new()
	UIThemeHelper.apply_rtl(tab_hb)
	tab_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(tab_hb)

	var tab_labels := [
		"خاطرات و مدارک",
		"توانایی‌ها",
		"دشمنان فصل دوم",
		"ناحیه‌های پنهان",
		"پیشرفت فصل‌ها",
	]
	_tab_buttons.clear()
	for ti in range(tab_labels.size()):
		var tbtn := Button.new()
		tbtn.text = tab_labels[ti]
		UIThemeHelper.apply_rtl(tbtn)
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tbtn.add_theme_font_override("font", UIThemeHelper.get_sahel_bold())
		tbtn.add_theme_font_size_override("font_size", 16 if _is_touch else 14)
		tbtn.custom_minimum_size = Vector2(138 if _is_touch else 124, 44 if _is_touch else 34)
		var tab_idx := ti
		tbtn.pressed.connect(func() -> void:
			_switch_tab(tab_idx)
		)
		tab_hb.add_child(tbtn)
		_tab_buttons.append(tbtn)

	# Thin golden ornamental divider
	_divider = ColorRect.new()
	_divider.custom_minimum_size = Vector2(0, 1)
	_divider.color = Color(0.95, 0.85, 0.56, 0.36)
	root_vb.add_child(_divider)

	# Main split body (RTL: index list on right, animated detail page on left)
	var body_hb := HBoxContainer.new()
	UIThemeHelper.apply_rtl(body_hb)
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 20)
	root_vb.add_child(body_hb)

	# Right column: entries list
	_list_panel = PanelContainer.new()
	UIThemeHelper.apply_rtl(_list_panel)
	_list_panel.custom_minimum_size = Vector2(286, 0)
	body_hb.add_child(_list_panel)

	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_panel.add_child(list_scroll)

	_list_vb = VBoxContainer.new()
	UIThemeHelper.apply_rtl(_list_vb)
	_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vb.add_theme_constant_override("separation", 7)
	list_scroll.add_child(_list_vb)

	# Left column: animated detail page
	_page_panel = PanelContainer.new()
	UIThemeHelper.apply_rtl(_page_panel)
	_page_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_child(_page_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page_panel.add_child(scroll)

	_page_content = VBoxContainer.new()
	UIThemeHelper.apply_rtl(_page_content)
	_page_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_page_content)

	var meta_hb := HBoxContainer.new()
	UIThemeHelper.apply_rtl(meta_hb)
	meta_hb.add_theme_constant_override("separation", 12)
	_page_content.add_child(meta_hb)

	_page_badge = Label.new()
	UIThemeHelper.apply_rtl(_page_badge)
	_page_badge.add_theme_font_override("font", UIThemeHelper.get_sahel_bold())
	_page_badge.add_theme_font_size_override("font_size", 16 if _is_touch else 14)
	_page_badge.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_SELECTED)
	meta_hb.add_child(_page_badge)

	_page_region = Label.new()
	UIThemeHelper.apply_rtl(_page_region)
	_page_region.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_region.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_page_region.add_theme_font_override("font", UIThemeHelper.get_sahel_regular())
	_page_region.add_theme_font_size_override("font_size", 15 if _is_touch else 13)
	_page_region.add_theme_color_override("font_color", UIThemeHelper.COLOR_CYAN_SOFT)
	meta_hb.add_child(_page_region)

	_page_title = Label.new()
	UIThemeHelper.style_marhey_title(_page_title, 28 if _is_touch else 25, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_page_content.add_child(_page_title)

	_page_image_frame = PanelContainer.new()
	_page_content.add_child(_page_image_frame)

	_page_image = TextureRect.new()
	_page_image.custom_minimum_size = Vector2(0, 200)
	_page_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_page_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_page_image_frame.add_child(_page_image)

	_page_locked_box = PanelContainer.new()
	_page_locked_box.custom_minimum_size = Vector2(0, 165)
	_page_locked_box.visible = false
	_page_content.add_child(_page_locked_box)

	var lock_center := CenterContainer.new()
	_page_locked_box.add_child(lock_center)

	_page_locked_label = Label.new()
	UIThemeHelper.style_gandom_story_label(_page_locked_label, 19 if _is_touch else 17, HORIZONTAL_ALIGNMENT_CENTER, 1.95)
	_page_locked_label.custom_minimum_size = Vector2(440, 0)
	_page_locked_label.add_theme_color_override("font_color", Color(0.86, 0.90, 0.94, 0.80))
	lock_center.add_child(_page_locked_label)

	_page_body = Label.new()
	UIThemeHelper.style_gandom_story_label(_page_body, 19 if _is_touch else 17, HORIZONTAL_ALIGNMENT_RIGHT, 1.95)
	_page_content.add_child(_page_body)

	_apply_theme(GameState.active_chapter == 2)


func _apply_theme(is_ch2: bool) -> void:
	_current_ch2_theme = is_ch2
	if is_ch2:
		_backdrop.color = Color(0.028, 0.024, 0.068, 0.84)
		_book_card.add_theme_stylebox_override("panel", UIThemeHelper.make_chapter_panel(true, 22, 26, 20, false, true))
		_list_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_frosted_panel(Color(0.044, 0.040, 0.102, 0.72), UIThemeHelper.COLOR_CH2_BORDER_SILVER, 16, 14, 14, 1))
		_page_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_frosted_panel(Color(0.052, 0.046, 0.118, 0.74), UIThemeHelper.COLOR_CH2_GOLD_BORDER, 16, 24, 20, 1))
		_page_image_frame.add_theme_stylebox_override("panel", UIThemeHelper.make_frosted_panel(Color(0.032, 0.028, 0.074, 0.88), UIThemeHelper.COLOR_CH2_GOLD_BORDER, 14, 6, 6, 1))
		_page_locked_box.add_theme_stylebox_override("panel", UIThemeHelper.make_frosted_panel(Color(0.042, 0.038, 0.098, 0.72), UIThemeHelper.COLOR_CH2_BORDER_SILVER, 14, 20, 20, 1))
		_divider.color = Color(0.95, 0.85, 0.58, 0.44)
		_summary_label.add_theme_color_override("font_color", UIThemeHelper.COLOR_CH2_LAVENDER_SOFT)
		_page_region.add_theme_color_override("font_color", UIThemeHelper.COLOR_CH2_LAVENDER_SOFT)
	else:
		_backdrop.color = Color(0.008, 0.035, 0.05, 0.80)
		_book_card.add_theme_stylebox_override("panel", UIThemeHelper.make_frosted_panel(Color(0.02, 0.08, 0.11, 0.88), Color(0.93, 0.81, 0.50, 0.68), 22, 26, 20, 1))
		_list_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_frosted_panel(Color(0.015, 0.06, 0.09, 0.66), Color(0.95, 0.85, 0.56, 0.30), 16, 14, 14, 1))
		_page_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_frosted_panel(Color(0.020, 0.082, 0.110, 0.68), Color(0.95, 0.85, 0.56, 0.36), 16, 24, 20, 1))
		_page_image_frame.add_theme_stylebox_override("panel", UIThemeHelper.make_frosted_panel(Color(0.01, 0.05, 0.07, 0.85), Color(0.95, 0.85, 0.56, 0.45), 14, 6, 6, 1))
		_page_locked_box.add_theme_stylebox_override("panel", UIThemeHelper.make_frosted_panel(Color(0.015, 0.06, 0.08, 0.68), Color(0.60, 0.82, 0.84, 0.28), 14, 20, 20, 1))
		_divider.color = Color(0.95, 0.85, 0.56, 0.36)
		_summary_label.add_theme_color_override("font_color", UIThemeHelper.COLOR_CYAN_SOFT)
		_page_region.add_theme_color_override("font_color", UIThemeHelper.COLOR_CYAN_SOFT)

	UIThemeHelper.style_chapter_action_button(_close_btn, false, _is_touch, is_ch2)
	_close_btn.custom_minimum_size = Vector2(120 if _is_touch else 96, 56 if _is_touch else 38)
	_style_tab_buttons()


func _style_tab_buttons() -> void:
	for ti in range(_tab_buttons.size()):
		var btn := _tab_buttons[ti]
		var sel := ti == _active_tab
		if _current_ch2_theme:
			var bg := Color(0.18, 0.15, 0.34, 0.84) if sel else Color(0.07, 0.06, 0.16, 0.52)
			var bd := UIThemeHelper.COLOR_CH2_GOLD_HIGHLIGHT if sel else Color(0.74, 0.72, 0.92, 0.30)
			btn.add_theme_stylebox_override("normal", UIThemeHelper.make_frosted_panel(bg, bd, 12, 12, 5, 1))
			btn.add_theme_stylebox_override("hover", UIThemeHelper.make_frosted_panel(Color(0.22, 0.18, 0.40, 0.88), UIThemeHelper.COLOR_CH2_GOLD_HIGHLIGHT, 12, 12, 5, 1))
			btn.add_theme_stylebox_override("pressed", UIThemeHelper.make_frosted_panel(bg, UIThemeHelper.COLOR_MARHEY_GOLD, 12, 12, 5, 1))
			btn.add_theme_color_override("font_color", UIThemeHelper.COLOR_CH2_GOLD_HIGHLIGHT if sel else UIThemeHelper.COLOR_CH2_SILVER)
			btn.add_theme_color_override("font_hover_color", UIThemeHelper.COLOR_MARHEY_HIGHLIGHT)
		else:
			var bg1 := Color(0.07, 0.21, 0.24, 0.80) if sel else Color(0.02, 0.09, 0.12, 0.50)
			var bd1 := UIThemeHelper.COLOR_SAHEL_SELECTED if sel else Color(0.92, 0.82, 0.54, 0.28)
			btn.add_theme_stylebox_override("normal", UIThemeHelper.make_frosted_panel(bg1, bd1, 12, 12, 5, 1))
			btn.add_theme_stylebox_override("hover", UIThemeHelper.make_frosted_panel(Color(0.11, 0.28, 0.32, 0.84), UIThemeHelper.COLOR_SAHEL_SELECTED, 12, 12, 5, 1))
			btn.add_theme_stylebox_override("pressed", UIThemeHelper.make_frosted_panel(bg1, UIThemeHelper.COLOR_MARHEY_GOLD, 12, 12, 5, 1))
			btn.add_theme_color_override("font_color", UIThemeHelper.COLOR_SAHEL_SELECTED if sel else UIThemeHelper.COLOR_SAHEL_DEFAULT)
			btn.add_theme_color_override("font_hover_color", UIThemeHelper.COLOR_MARHEY_HIGHLIGHT)


func is_journal_open() -> bool:
	return _is_open


func open_journal() -> void:
	if _is_open:
		return
	_is_open = true
	visible = true
	_apply_theme(GameState.active_chapter == 2)
	_refresh_summary()
	_rebuild_tab_list()
	_select_entry(_selected_index, false)
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	modulate.a = 0.0
	_book_card.scale = Vector2(0.96, 0.96)
	_book_card.pivot_offset = _book_card.size * 0.5
	_open_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	_open_tween.tween_property(self, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(_book_card, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	AudioManager.play_sfx("sanctuary", -10.0, 1.15)


func close_journal() -> void:
	if not _is_open:
		return
	_is_open = false
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	_open_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_open_tween.tween_property(self, "modulate:a", 0.0, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_open_tween.tween_callback(func() -> void:
		if not is_inside_tree():
			return
		visible = false
		closed.emit()
	)


func _switch_tab(tab_idx: int) -> void:
	if _active_tab == tab_idx:
		return
	_active_tab = tab_idx
	_selected_index = 0
	_style_tab_buttons()
	_rebuild_tab_list()
	_select_entry(0, true)
	AudioManager.play_sfx("sanctuary", -13.0, 1.22)


func _refresh_summary() -> void:
	var mem_count := GameState.collected_memories.size() + GameState.ch2_collected_memories.size()
	var ev_count := 0
	if GameState.has_evidence("evidence_01") or GameState.chapter_1_completed:
		ev_count += 1
	if GameState.has_evidence("evidence_02") or GameState.chapter_2_completed:
		ev_count += 1
	var pct := GameState.get_active_chapter_completion_percent()
	var ch_lbl := "فصل دوم" if GameState.active_chapter == 2 else "فصل اول"
	var sec_cnt := GameState.ch2_discovered_secrets.size() if GameState.active_chapter == 2 else GameState.discovered_secrets.size()
	var sec_tot := 15 if GameState.active_chapter == 2 else 8
	_summary_label.text = UIThemeHelper.to_persian_digits(
		"پیشرفت %s: %d٪   •   خاطرات: %d از ۱۰   •   مدارک: %d از ۲   •   ناحیه‌های پنهان: %d از %d" % [
			ch_lbl, pct, mem_count, ev_count, sec_cnt, sec_tot
		]
	)


func _is_memory_entry_unlocked(entry: Dictionary) -> bool:
	var eid := str(entry.get("id", ""))
	if str(entry.get("type", "")) == "evidence":
		if eid == "evidence_01":
			return GameState.has_evidence(eid) or GameState.chapter_1_completed
		if eid == "evidence_02":
			return GameState.has_evidence(eid) or GameState.chapter_2_completed
		return GameState.has_evidence(eid)
	return GameState.has_memory(eid)


func _is_ability_entry_unlocked(entry: Dictionary) -> bool:
	var ids: Array = entry.get("ids", [])
	for aid in ids:
		if GameState.has_ability(str(aid)):
			return true
	return false


func _rebuild_tab_list() -> void:
	for child in _list_vb.get_children():
		child.queue_free()
	_entry_buttons.clear()
	_active_items.clear()

	match _active_tab:
		JournalTab.MEMORIES:
			_add_list_header("فصل اول؛ جنگل ارواح فراموش‌شده")
			for i in range(JOURNAL_ENTRIES.size()):
				var entry: Dictionary = JOURNAL_ENTRIES[i]
				if str(entry.get("id", "")) == "ch2_mem_1":
					_add_list_header("فصل دوم؛ باغ تارهای نقره‌ای")
				var unlocked := _is_memory_entry_unlocked(entry)
				var label_text := ("✦  %s: %s" % [str(entry["number"]), str(entry["title"])]) if unlocked else ("◇  %s: ناپیدا" % str(entry["number"]))
				_active_items.append({
					"unlocked": unlocked,
					"badge": str(entry["number"]),
					"region": str(entry["region"]),
					"title": str(entry["title"]),
					"image": str(entry.get("image", "")),
					"body": str(entry["body"]),
					"locked_title": "خاطره‌ای در مه نهفته است",
					"locked_hint": str(entry["locked_hint"]),
				})
				_add_list_button(label_text, _active_items.size() - 1)

		JournalTab.ABILITIES:
			_add_list_header("توانایی‌های جدید فصل دوم (۳ توانایی)")
			for i in range(ABILITY_ENTRIES.size()):
				var ab: Dictionary = ABILITY_ENTRIES[i]
				if i == 3:
					_add_list_header("توانایی‌های پایه (فصل اول)")
				var unlocked := _is_ability_entry_unlocked(ab)
				var lbl := ("✦  %s" % str(ab["title"])) if unlocked else ("◇  %s (قفل)" % str(ab["title"]))
				_active_items.append({
					"unlocked": unlocked,
					"badge": str(ab["badge"]),
					"region": str(ab["region"]),
					"title": str(ab["title"]),
					"image": "",
					"body": str(ab["body"]),
					"locked_title": str(ab["title"]) + " — هنوز بیدار نشده",
					"locked_hint": str(ab["locked_hint"]),
				})
				_add_list_button(lbl, _active_items.size() - 1)

		JournalTab.ENEMIES:
			_add_list_header("دشمنان فصل دوم؛ باغ تارهای نقره‌ای (۶ گونه)")
			for en in CH2_ENEMY_ENTRIES:
				_active_items.append({
					"unlocked": true,
					"badge": str(en["badge"]),
					"region": str(en["region"]),
					"title": str(en["title"]),
					"image": "",
					"body": str(en["body"]),
					"locked_title": "",
					"locked_hint": "",
				})
				_add_list_button("✦  " + str(en["title"]), _active_items.size() - 1)

			_add_list_header("نگهبانان و باس‌های فصل دوم")
			var boss_items := [
				{
					"title": "بافنده‌ی خاموش",
					"region": "مهدِ متروک",
					"defeated": GameState.is_miniboss_defeated("silent_weaver"),
					"body": "روحی اندوهگین و مینی‌باسِ مهدِ متروک که با تارهای سیاه از گهواره‌های خالی پاسداری می‌کرد. با آرام کردنش، خاطره‌ی لالایی آزاد می‌شود.",
				},
				{
					"title": "شوالیه‌ی تارهای سیاه",
					"region": "شوالیه‌ی سقوط‌کرده",
					"defeated": GameState.is_miniboss_defeated("fallen_knight"),
					"body": "شوالیه‌ای بلندقامت که در بند سه لنگر ابریشم سیاه گرفتار شده بود. پس از رهاسازی، «مهر نقره‌ای شکسته» را به لومی می‌سپارد.",
				},
				{
					"title": "آراخنا؛ بافنده‌ی تارهای نقره‌ای",
					"region": "کاخِ تارهای نقره‌ای",
					"defeated": GameState.boss_silver_loom_defeated or GameState.chapter_2_completed,
					"body": "باس نهایی فصل دوم در چهار مرحله؛ مادری اندوهگین که پس از از دست دادن فرزندش، خاطرات ارواح جنگل را در کاخ نقره‌ای گرد آورده بود. با پاک‌سازی او، سرنخ دوم آشکار می‌شود.",
				},
			]
			for bi in boss_items:
				var def_tag := "آرام شده ✓" if bool(bi["defeated"]) else "در انتظار رویارویی"
				_active_items.append({
					"unlocked": true,
					"badge": "نگهبان فصل دوم  •  " + def_tag,
					"region": str(bi["region"]),
					"title": str(bi["title"]),
					"image": "",
					"body": str(bi["body"]),
					"locked_title": "",
					"locked_hint": "",
				})
				_add_list_button(("✦  " if bool(bi["defeated"]) else "◇  ") + str(bi["title"]), _active_items.size() - 1)

		JournalTab.HIDDEN:
			_add_list_header(UIThemeHelper.to_persian_digits("ناحیه‌های پنهان فصل دوم (%d از ۱۵)" % GameState.ch2_discovered_secrets.size()))
			var ch1_header_added := false
			for hr in HIDDEN_REGION_ENTRIES:
				var ch_num: int = int(hr["chapter"])
				if ch_num == 1 and not ch1_header_added:
					ch1_header_added = true
					_add_list_header(UIThemeHelper.to_persian_digits("ناحیه‌های پنهان فصل اول (%d از ۸)" % GameState.discovered_secrets.size()))
				var sid := str(hr["id"])
				var found := GameState.has_secret(sid)
				var lbl := ("✦  " + str(hr["title"])) if found else ("◇  ناحیه‌ی پنهان (" + str(hr["region"]) + ")")
				_active_items.append({
					"unlocked": found,
					"badge": ("فصل دوم" if ch_num == 2 else "فصل اول") + "  •  " + ("کشف‌شده ✓" if found else "کشف‌نشده"),
					"region": str(hr["region"]),
					"title": str(hr["title"]),
					"image": "",
					"body": str(hr["desc"]) + "\n\nاین خلوتگاه پنهان در دفترچه خاطرات لومی ثبت شده است.",
					"locked_title": "ناحیه‌ای پنهان در " + str(hr["region"]),
					"locked_hint": "در میان مسیرهای فرعی، پشت آبشارها یا با کمک «بینش خاطره» در " + str(hr["region"]) + " جستجو کنید...",
				})
				_add_list_button(lbl, _active_items.size() - 1)

		JournalTab.PROGRESS:
			_add_list_header("درصد تکمیل و آمار فصل‌ها")
			var ch1_pct := GameState.get_chapter_1_completion_percent()
			var ch2_pct := GameState.get_chapter_2_completion_percent()
			var ch1_mins := int(GameState.play_time_sec) / 60
			var ch1_secs := int(GameState.play_time_sec) % 60
			var ch2_mins := int(GameState.ch2_play_time_sec) / 60
			var ch2_secs := int(GameState.ch2_play_time_sec) % 60

			var ch2_ab_cnt := 0
			if GameState.has_ability("spirit_thread") or GameState.has_ability("silver_grapple"):
				ch2_ab_cnt += 1
			if GameState.has_ability("memory_vision") or GameState.has_ability("resonance_pulse"):
				ch2_ab_cnt += 1
			if GameState.has_ability("silver_reflection") or GameState.has_ability("moonlit_phase"):
				ch2_ab_cnt += 1

			var ch2_body := UIThemeHelper.to_persian_digits(
				"درصد تکمیل فصل دوم: %d٪\n" % ch2_pct
				+ "وضعیت فصل: %s\n\n" % ("تکمیل شده ✓" if GameState.chapter_2_completed else "در حال پیشرفت")
				+ "•  محراب‌های روشن‌شده: %d از ۱۸\n" % GameState.ch2_activated_sanctuaries.size()
				+ "•  خاطرات اختیاری: %d از ۷\n" % GameState.ch2_collected_memories.size()
				+ "•  سرنخ دوم (انگشتر مرد ناشناس): %s\n" % ("کشف شده ✓" if (GameState.has_evidence("evidence_02") or GameState.chapter_2_completed) else "کشف نشده")
				+ "•  توانایی‌های فصل دوم: %d از ۳\n" % ch2_ab_cnt
				+ "•  ناحیه‌های پنهان کشف‌شده: %d از ۱۵\n" % GameState.ch2_discovered_secrets.size()
				+ "•  معماهای حل‌شده: %d از ۱۰\n" % GameState.ch2_solved_puzzles.size()
				+ "•  مینی‌باس‌های شکست‌خورده: %d از ۳\n" % GameState.ch2_defeated_minibosses.size()
				+ "•  مأموریت‌های فرعی تکمیل‌شده: %d\n" % GameState.ch2_completed_quests.size()
				+ "•  باس نهایی (آراخنا): %s\n" % ("پاک‌سازی شده ✓" if (GameState.boss_silver_loom_defeated or GameState.chapter_2_completed) else "در انتظار")
				+ "•  زمان بازی: %02d:%02d" % [ch2_mins, ch2_secs]
			)
			_active_items.append({
				"unlocked": true,
				"badge": UIThemeHelper.to_persian_digits("تکمیل فصل دوم: %d٪" % ch2_pct),
				"region": "باغ تارهای نقره‌ای",
				"title": "فصل دوم؛ باغ تارهای نقره‌ای",
				"image": "",
				"body": ch2_body,
				"locked_title": "",
				"locked_hint": "",
			})
			_add_list_button(UIThemeHelper.to_persian_digits("✦  فصل دوم (%d٪)" % ch2_pct), 0)

			var ch1_body := UIThemeHelper.to_persian_digits(
				"درصد تکمیل فصل اول: %d٪\n" % ch1_pct
				+ "وضعیت فصل: %s\n\n" % ("تکمیل شده ✓" if GameState.chapter_1_completed else "در حال پیشرفت")
				+ "•  محراب‌های روشن‌شده: %d از ۱۲\n" % GameState.activated_sanctuaries.size()
				+ "•  خاطرات یافت‌شده: %d از ۳\n" % GameState.collected_memories.size()
				+ "•  مدرک ۰۱ (گردنبند شکسته مادر): %s\n" % ("کشف شده ✓" if (GameState.has_evidence("evidence_01") or GameState.chapter_1_completed) else "کشف نشده")
				+ "•  ناحیه‌های پنهان کشف‌شده: %d از ۸\n" % GameState.discovered_secrets.size()
				+ "•  معماهای حل‌شده: %d از ۶\n" % GameState.solved_puzzles.size()
				+ "•  باس نهایی (نگهبان نفرین‌شده): %s\n" % ("پاک‌سازی شده ✓" if (GameState.boss_cursed_guardian_defeated or GameState.chapter_1_completed) else "در انتظار")
				+ "•  زمان بازی: %02d:%02d" % [ch1_mins, ch1_secs]
			)
			_active_items.append({
				"unlocked": true,
				"badge": UIThemeHelper.to_persian_digits("تکمیل فصل اول: %d٪" % ch1_pct),
				"region": "جنگل ارواح فراموش‌شده",
				"title": "فصل اول؛ جنگل ارواح فراموش‌شده",
				"image": "",
				"body": ch1_body,
				"locked_title": "",
				"locked_hint": "",
			})
			_add_list_button(UIThemeHelper.to_persian_digits("✦  فصل اول (%d٪)" % ch1_pct), 1)


func _add_list_header(text: String) -> void:
	var h := Label.new()
	h.text = text
	UIThemeHelper.style_marhey_title(h, 15 if _is_touch else 13, false, HORIZONTAL_ALIGNMENT_RIGHT)
	if _current_ch2_theme:
		h.add_theme_color_override("font_color", UIThemeHelper.COLOR_CH2_GOLD_HIGHLIGHT)
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list_vb.add_child(h)


func _add_list_button(label_text: String, idx: int) -> void:
	var btn := Button.new()
	btn.text = label_text
	UIThemeHelper.style_chapter_menu_button(btn, 16 if _is_touch else 14, _is_touch, HORIZONTAL_ALIGNMENT_RIGHT, false, _current_ch2_theme)
	btn.custom_minimum_size = Vector2(238, 48 if _is_touch else 38)
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.pressed.connect(func() -> void:
		_select_entry(idx, true)
	)
	_list_vb.add_child(btn)
	_entry_buttons.append(btn)


func _select_entry(idx: int, animate: bool) -> void:
	if _active_items.is_empty():
		return
	_selected_index = clampi(idx, 0, _active_items.size() - 1)
	var item: Dictionary = _active_items[_selected_index]
	var unlocked := bool(item.get("unlocked", false))

	for i in range(_entry_buttons.size()):
		var is_sel := i == _selected_index
		var btn := _entry_buttons[i]
		btn.add_theme_stylebox_override("normal", UIThemeHelper.make_chapter_menu_style(is_sel, is_sel, _current_ch2_theme))
		if is_sel:
			btn.add_theme_color_override("font_color", UIThemeHelper.COLOR_CH2_GOLD_HIGHLIGHT if _current_ch2_theme else UIThemeHelper.COLOR_SAHEL_SELECTED)
		else:
			var u := bool(_active_items[i].get("unlocked", false))
			var def_col := UIThemeHelper.COLOR_CH2_SILVER if _current_ch2_theme else UIThemeHelper.COLOR_SAHEL_DEFAULT
			btn.add_theme_color_override("font_color", def_col if u else UIThemeHelper.COLOR_SAHEL_DISABLED)

	_page_badge.text = str(item.get("badge", ""))
	_page_region.text = str(item.get("region", ""))

	if unlocked:
		_page_title.text = str(item.get("title", ""))
		var img_path := str(item.get("image", ""))
		if not img_path.is_empty() and ResourceLoader.exists(img_path):
			var tex: Texture2D = load(img_path)
			_page_image.texture = tex
			_page_image_frame.visible = tex != null
		else:
			_page_image_frame.visible = false
		_page_locked_box.visible = false
		_page_body.visible = true
		var body_str := str(item.get("body", ""))
		if animate:
			UIThemeHelper.reveal_persian_text(_page_body, body_str, 0.56)
		else:
			_page_body.visible_ratio = 1.0
			_page_body.modulate.a = 1.0
			_page_body.text = body_str
	else:
		_page_title.text = str(item.get("locked_title", "در مه نهفته است"))
		_page_image_frame.visible = false
		_page_locked_box.visible = true
		_page_locked_label.text = str(item.get("locked_hint", ""))
		_page_body.visible = false

	if animate and _page_content != null:
		if _page_tween != null and _page_tween.is_valid():
			_page_tween.kill()
		_page_content.modulate.a = 0.0
		_page_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_page_tween.tween_property(_page_content, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("pause") or (event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE):
		close_journal()
		get_viewport().set_input_as_handled()
