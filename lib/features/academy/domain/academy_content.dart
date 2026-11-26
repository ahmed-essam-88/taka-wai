class LText {
  final String ar;
  final String en;
  const LText(this.ar, this.en);
  String of(bool isAr) => isAr ? ar : en;
}

class QuizQuestion {
  final LText question;
  final List<LText> options;
  final int correct; // index
  final LText explanation;
  const QuizQuestion(this.question, this.options, this.correct, this.explanation);
}

class Lesson {
  final String id;
  final LText title;
  final String category; // saving | efficiency | renewable | environment
  final List<LText> paragraphs;
  final List<QuizQuestion> quiz;
  const Lesson(this.id, this.title, this.category, this.paragraphs, this.quiz);
}

/// Educational content. Statements are kept general and conservative.
const lessons = <Lesson>[
  Lesson(
    'l_kwh',
    LText('ما هو الكيلوواط ساعة؟', 'What is a kilowatt-hour?'),
    'efficiency',
    [
      LText('الكيلوواط ساعة (ك.و.س) هو وحدة الطاقة التي تُحاسَب عليها فاتورة الكهرباء. جهاز قدرته 1000 وات يعمل ساعة كاملة يستهلك 1 ك.و.س.',
          'The kilowatt-hour (kWh) is the unit of energy your electricity bill is based on. A 1000-watt device running for one full hour uses 1 kWh.'),
      LText('لحساب استهلاك جهاز: اضرب قدرته بالوات في ساعات التشغيل، ثم اقسم على 1000. القدرة مكتوبة عادة على ملصق الجهاز.',
          'To estimate a device: multiply its watts by the hours it runs, then divide by 1000. The wattage is usually printed on the device label.'),
      LText('الوات هو معدل استهلاك لحظي، أما الكيلوواط ساعة فهو الكمية المستهلكة عبر الزمن.',
          'The watt is an instantaneous rate; the kilowatt-hour is the amount used over time.'),
    ],
    [
      QuizQuestion(
          LText('جهاز 500 وات يعمل ساعتين. كم يستهلك؟', 'A 500 W device runs for 2 hours. How much does it use?'),
          [LText('0.5 ك.و.س', '0.5 kWh'), LText('1 ك.و.س', '1 kWh'), LText('2 ك.و.س', '2 kWh')],
          1,
          LText('500 × 2 ÷ 1000 = 1 ك.و.س', '500 x 2 / 1000 = 1 kWh')),
      QuizQuestion(
          LText('ما الذي تقيسه الفاتورة؟', 'What does your bill measure?'),
          [LText('القدرة اللحظية', 'Instant power'), LText('الطاقة المستهلكة (ك.و.س)', 'Energy used (kWh)'), LText('الجهد الكهربائي', 'Voltage')],
          1,
          LText('الفاتورة تعتمد على الطاقة المستهلكة بالكيلوواط ساعة.', 'Bills are based on energy used in kWh.')),
      QuizQuestion(
          LText('أين تجد قدرة الجهاز بالوات غالباً؟', 'Where do you usually find a device\'s wattage?'),
          [LText('على ملصق الجهاز', 'On the device label'), LText('في لون الجهاز', 'In its colour'), LText('في طول السلك', 'In the cable length')],
          0,
          LText('الملصق أو دليل الاستخدام يذكر القدرة.', 'The label or manual lists the power.')),
    ],
  ),
  Lesson(
    'l_standby',
    LText('الاستهلاك في وضع الاستعداد', 'Standby power'),
    'saving',
    [
      LText('كثير من الأجهزة تستهلك كهرباء قليلة وهي مطفأة لكنها متصلة بالمقبس، مثل التلفزيون والشواحن وأجهزة الاستقبال.',
          'Many devices draw a small amount of power while "off" but plugged in, such as TVs, chargers and set-top boxes.'),
      LText('الاستهلاك لكل جهاز صغير عادة، لكنه يتراكم على مدار الساعة طوال الشهر وفي كل أجهزة المنزل.',
          'Each device is usually small, but it adds up around the clock across the month and across all devices at home.'),
      LText('الحل البسيط: استخدم مشترك كهرباء بمفتاح وافصل ما لا تستخدمه.',
          'A simple fix: use a power strip with a switch and cut power to what you are not using.'),
    ],
    [
      QuizQuestion(
          LText('جهاز مطفأ ومتصل بالمقبس قد...', 'A device that is off but plugged in may...'),
          [LText('لا يستهلك شيئاً أبداً', 'never use any power'), LText('يستهلك قدراً صغيراً باستمرار', 'draw a small amount continuously'), LText('يولّد كهرباء', 'generate electricity')],
          1,
          LText('وضع الاستعداد يستهلك قدراً صغيراً طوال الوقت.', 'Standby draws a small amount all the time.')),
      QuizQuestion(
          LText('أفضل طريقة لقطع استهلاك الاستعداد؟', 'Best way to cut standby use?'),
          [LText('مشترك بمفتاح وفصل الأجهزة', 'A switched power strip'), LText('تغطية الجهاز', 'Covering the device'), LText('رفع الصوت', 'Turning the volume up')],
          0,
          LText('قطع التيار تماماً يوقف الاستهلاك.', 'Cutting power fully stops the draw.')),
      QuizQuestion(
          LText('لماذا يهم استهلاك الاستعداد رغم صغره؟', 'Why does standby matter despite being small?'),
          [LText('لأنه يعمل ساعات طويلة ولعدة أجهزة', 'It runs for long hours across many devices'), LText('لأنه مرتفع جداً دائماً', 'It is always very high'), LText('لا يهم', 'It does not')],
          0,
          LText('الاستهلاك الصغير × ساعات الشهر × عدد الأجهزة = كمية ملحوظة.', 'Small draw x hours in a month x many devices adds up.')),
    ],
  ),
  Lesson(
    'l_ac',
    LText('توفير كهرباء التكييف', 'Saving on air conditioning'),
    'saving',
    [
      LText('التكييف من أكثر الأجهزة المنزلية استهلاكاً للكهرباء لأن قدرته عالية وتشغيله لساعات طويلة.',
          'Air conditioners are among the biggest home electricity users because of their high power and long running hours.'),
      LText('ضبط درجة الحرارة على مستوى مريح أعلى قليلاً يقلل استهلاك الضاغط. كل درجة تساعد، وإن اختلفت النسبة حسب الجهاز.',
          'Setting the thermostat a little higher cuts compressor use. Every degree helps, though the exact effect depends on the unit.'),
      LText('نظّف الفلاتر بانتظام، وأغلق الأبواب والنوافذ، وقلل دخول الشمس بالستائر، واستخدم مؤقتاً عند النوم.',
          'Clean filters regularly, keep doors and windows shut, block sun with curtains, and use a timer when sleeping.'),
    ],
    [
      QuizQuestion(
          LText('لماذا يستهلك التكييف الكثير؟', 'Why does an AC use a lot?'),
          [LText('قدرته عالية وساعات تشغيله طويلة', 'High power and long running hours'), LText('لأنه كبير الحجم فقط', 'Only because it is big'), LText('بسبب لونه', 'Because of its colour')],
          0,
          LText('الاستهلاك = القدرة × الساعات.', 'Use = power x hours.')),
      QuizQuestion(
          LText('أي إجراء يقلل استهلاك التكييف؟', 'Which action reduces AC use?'),
          [LText('ترك النوافذ مفتوحة', 'Leaving windows open'), LText('تنظيف الفلاتر وإغلاق النوافذ', 'Cleaning filters and closing windows'), LText('خفض الحرارة لأقل درجة', 'Setting the lowest temperature')],
          1,
          LText('الفلاتر النظيفة وعزل الغرفة يخفضان الحمل.', 'Clean filters and a sealed room lower the load.')),
      QuizQuestion(
          LText('استخدام مؤقت عند النوم يساعد لأنه...', 'A sleep timer helps because it...'),
          [LText('يقلل ساعات التشغيل', 'cuts running hours'), LText('يرفع القدرة', 'raises power'), LText('يلوّن الهواء', 'colours the air')],
          0,
          LText('ساعات أقل تعني طاقة أقل.', 'Fewer hours means less energy.')),
    ],
  ),
  Lesson(
    'l_led',
    LText('الإضاءة الموفرة LED', 'Efficient LED lighting'),
    'efficiency',
    [
      LText('مصابيح LED تعطي نفس الإضاءة تقريباً بقدرة أقل بكثير من المصابيح المتوهجة القديمة، كما تعمر أطول.',
          'LED bulbs give about the same light for much less power than old incandescent bulbs, and last longer.'),
      LText('عند الشراء قارن شدة الإضاءة (لومن) وليس الوات فقط.',
          'When buying, compare brightness (lumens), not just watts.'),
      LText('أطفئ الإضاءة في الغرف الفارغة، فأرخص كيلوواط ساعة هو الذي لا يُستهلك.',
          'Switch lights off in empty rooms. The cheapest kilowatt-hour is the one you do not use.'),
    ],
    [
      QuizQuestion(
          LText('مقارنة بالمصباح المتوهج، مصباح LED يحتاج...', 'Compared to an incandescent bulb, an LED needs...'),
          [LText('قدرة أقل لنفس الإضاءة تقريباً', 'less power for about the same light'), LText('قدرة أكبر', 'more power'), LText('نفس القدرة تماماً', 'exactly the same power')],
          0,
          LText('هذه ميزة LED الأساسية.', 'That is the main LED benefit.')),
      QuizQuestion(
          LText('عند شراء لمبة، ماذا تقارن؟', 'When buying a bulb, what should you compare?'),
          [LText('اللومن (شدة الإضاءة)', 'Lumens (brightness)'), LText('لون الغلاف فقط', 'Only the bulb colour'), LText('الشكل فقط', 'Only the shape')],
          0,
          LText('اللومن يقيس الإضاءة الفعلية.', 'Lumens measure actual light output.')),
      QuizQuestion(
          LText('أرخص كيلوواط ساعة هو...', 'The cheapest kilowatt-hour is...'),
          [LText('الذي لا يُستهلك', 'the one you do not use'), LText('الأقل سعراً في الفاتورة', 'the cheapest on the bill'), LText('الذي يُستهلك ليلاً', 'the one used at night')],
          0,
          LText('تجنب الاستهلاك غير الضروري هو أوفر خيار.', 'Avoiding needless use is the best saving.')),
    ],
  ),
  Lesson(
    'l_renew',
    LText('الطاقة المتجددة', 'Renewable energy'),
    'renewable',
    [
      LText('الطاقة المتجددة تأتي من مصادر تتجدد طبيعياً مثل الشمس والرياح والمياه. لا تنضب مثل الوقود الأحفوري.',
          'Renewable energy comes from sources that naturally replenish, such as sun, wind and water. They do not run out like fossil fuels.'),
      LText('الألواح الشمسية تحوّل ضوء الشمس إلى كهرباء، وتوربينات الرياح تحوّل حركة الهواء إلى كهرباء.',
          'Solar panels turn sunlight into electricity, and wind turbines turn moving air into electricity.'),
      LText('تقليل استهلاكك أولاً يجعل أي نظام شمسي تركبه لاحقاً أصغر وأرخص.',
          'Cutting your use first makes any solar system you install later smaller and cheaper.'),
    ],
    [
      QuizQuestion(
          LText('أي مما يلي مصدر متجدد؟', 'Which of these is renewable?'),
          [LText('الفحم', 'Coal'), LText('الرياح', 'Wind'), LText('الغاز الطبيعي', 'Natural gas')],
          1,
          LText('الرياح تتجدد طبيعياً.', 'Wind replenishes naturally.')),
      QuizQuestion(
          LText('الألواح الشمسية تحوّل...', 'Solar panels convert...'),
          [LText('الرياح إلى ماء', 'wind into water'), LText('ضوء الشمس إلى كهرباء', 'sunlight into electricity'), LText('الكهرباء إلى ضوء', 'electricity into light')],
          1,
          LText('الخلايا الكهروضوئية تنتج كهرباء من الضوء.', 'Photovoltaic cells make electricity from light.')),
      QuizQuestion(
          LText('لماذا نقلل الاستهلاك قبل تركيب نظام شمسي؟', 'Why cut use before installing solar?'),
          [LText('ليصبح النظام أصغر وأرخص', 'So the system is smaller and cheaper'), LText('لا فائدة', 'No benefit'), LText('لأن الشمس تغيب', 'Because the sun sets')],
          0,
          LText('الحاجة الأقل تعني نظاماً أصغر.', 'Less demand means a smaller system.')),
    ],
  ),
  Lesson(
    'l_env',
    LText('الكهرباء والبيئة', 'Electricity and the environment'),
    'environment',
    [
      LText('جزء كبير من الكهرباء في العالم يُنتج بحرق الوقود الأحفوري، وهذا يطلق غازات تسبب الاحتباس الحراري.',
          'A large share of the world\'s electricity is made by burning fossil fuels, which releases greenhouse gases.'),
      LText('كل كيلوواط ساعة توفره يقلل الطلب على الإنتاج، وقد يقلل الانبعاثات بحسب مصدر الكهرباء في بلدك.',
          'Every kilowatt-hour you save reduces demand, and may reduce emissions depending on how your country makes electricity.'),
      LText('العادات الصغيرة المتكررة من ملايين البيوت تصنع فرقاً كبيراً.',
          'Small repeated habits across millions of homes make a big difference.'),
    ],
    [
      QuizQuestion(
          LText('حرق الوقود الأحفوري يطلق...', 'Burning fossil fuels releases...'),
          [LText('غازات الاحتباس الحراري', 'greenhouse gases'), LText('ضوء الشمس', 'sunlight'), LText('الهواء النقي فقط', 'only clean air')],
          0,
          LText('ثاني أكسيد الكربون من غازات الاحتباس.', 'Carbon dioxide is a greenhouse gas.')),
      QuizQuestion(
          LText('توفير الكهرباء يقلل...', 'Saving electricity reduces...'),
          [LText('الطلب على الإنتاج', 'demand on generation'), LText('طول اليوم', 'the length of the day'), LText('قدرة الأجهزة', 'device power ratings')],
          0,
          LText('طلب أقل يعني إنتاجاً أقل.', 'Less demand means less generation.')),
      QuizQuestion(
          LText('ما أثر العادات الصغيرة الجماعية؟', 'What is the effect of small habits at scale?'),
          [LText('أثر كبير', 'A big effect'), LText('لا أثر', 'None'), LText('أثر عكسي', 'The opposite')],
          0,
          LText('التراكم عبر ملايين البيوت يصنع فرقاً.', 'Millions of homes add up.')),
    ],
  ),
];
