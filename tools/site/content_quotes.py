# -*- coding: utf-8 -*-
"""Quote data for the Momentum website.

ACCURACY RULE: an author is named only where the attribution is well established
(the person's own writing/speech, or a classic text), and the work is cited.
Lines written for the site are attributed to "Momentum".
Hindi lines are translations unless the Hindi itself is the original (Kabir, Vrind).
"\n" inside a line = line break (verse).
"""

# Each quote:
#   who / who_hi       author (English / Hindi)
#   src / src_hi       work or reference (optional)
#   lines              list of (kind, lang, text)
#        kind: "orig"  = original-language text (Sanskrit, Tamil, Latin, or Hindi doha)
#              "main"  = English wording that is the author's own (or a published translation)
#              "tr"    = our translation (English or Hindi)

def Q(who, who_hi, lines, src=None, src_hi=None):
    return {"who": who, "who_hi": who_hi, "src": src, "src_hi": src_hi or src, "lines": lines}

def M(en, hi):
    """Original Momentum line, with our Hindi translation."""
    return Q("Momentum", "Momentum", [("main", "en", en), ("tr", "hi", hi)])

GITA = ("Bhagavad Gita", "श्रीमद्भगवद्गीता")

TOPICS = [
    {
        "slug": "discipline",
        "name": "Discipline", "name_hi": "अनुशासन",
        "title": "Discipline Quotes in English & Hindi | अनुशासन पर सुविचार – Momentum",
        "desc": "Discipline and self-control quotes with Hindi translations, from the Bhagavad Gita, Kabir, Aristotle and Benjamin Franklin. Copy or share on WhatsApp. अनुशासन पर प्रेरक सुविचार हिन्दी में।",
        "h1": "Discipline Quotes", "h1_hi": "अनुशासन पर सुविचार",
        "card": "Small promises, kept daily. Gita, Kabir, Aristotle and more.",
        "card_hi": "रोज़ निभाए गए छोटे वादे — गीता, कबीर, अरस्तू और भी।",
        "intro": "Discipline isn't about being hard on yourself. It's about keeping small promises often enough that they turn into who you are. These discipline quotes — from the Bhagavad Gita and Kabir to Aristotle and Benjamin Franklin — take ten seconds to read and can carry you through a tough day. Every quote has a Hindi version, and you can copy it or share it on WhatsApp.",
        "intro_hi": "अनुशासन का मतलब ख़ुद पर सख़्ती नहीं, बल्कि छोटे-छोटे वादों को इतनी बार निभाना है कि वे आपकी पहचान बन जाएँ। भगवद्गीता और कबीर से लेकर अरस्तू और बेंजामिन फ्रैंकलिन तक — अनुशासन पर ये सुविचार दस सेकंड में पढ़े जा सकते हैं और मुश्किल दिन में हौसला देते हैं। हर सुविचार हिन्दी में भी दिया गया है; आप इसे कॉपी कर सकते हैं या WhatsApp पर शेयर कर सकते हैं।",
        "practice": "Pick one habit you keep skipping. Make it small enough for your worst day, add it in Momentum and protect the streak for one week.",
        "practice_hi": "एक आदत चुनिए जो बार-बार छूट जाती है। उसे इतना छोटा बनाइए कि सबसे ख़राब दिन में भी हो सके, उसे Momentum में जोड़िए और एक हफ़्ते तक उसकी स्ट्रीक बचाइए।",
        "quotes": [
            Q("Aristotle", "अरस्तू", [
                ("main", "en", "We become just by doing just acts, temperate by doing temperate acts, brave by doing brave acts."),
                ("tr", "hi", "न्यायपूर्ण कर्म करके हम न्यायी बनते हैं, संयमित कर्म करके संयमी, और साहसी कर्म करके साहसी।"),
            ], src="Nicomachean Ethics, Book II (tr. W. D. Ross)"),
            Q("William James", "विलियम जेम्स", [
                ("main", "en", "Never suffer an exception to occur till the new habit is securely rooted in your life."),
                ("tr", "hi", "जब तक नई आदत आपके जीवन में पक्की जड़ न पकड़ ले, तब तक एक भी अपवाद मत होने दीजिए।"),
            ], src="The Principles of Psychology (1890), chapter “Habit”"),
            Q(GITA[0], GITA[1], [
                ("orig", "sa", "उद्धरेदात्मनात्मानं नात्मानमवसादयेत्।\nआत्मैव ह्यात्मनो बन्धुरात्मैव रिपुरात्मनः॥"),
                ("tr", "en", "Lift yourself up by your own self; do not let yourself sink. For you alone are your own friend, and you alone are your own enemy."),
                ("tr", "hi", "मनुष्य अपने द्वारा अपना उद्धार करे, स्वयं को नीचे न गिरने दे; क्योंकि मनुष्य आप ही अपना मित्र है और आप ही अपना शत्रु।"),
            ], src="Chapter 6, verse 5", src_hi="अध्याय 6, श्लोक 5"),
            Q("Laozi", "लाओत्से", [
                ("main", "en", "He who overcomes others is strong; he who overcomes himself is mighty."),
                ("tr", "hi", "जो दूसरों को जीतता है, वह बलवान है; जो स्वयं को जीतता है, वह महाबली है।"),
            ], src="Tao Te Ching, chapter 33 (tr. James Legge)"),
            Q("Kabir", "कबीर", [
                ("orig", "hi", "काल करे सो आज कर, आज करे सो अब।\nपल में परलय होएगी, बहुरि करेगा कब॥"),
                ("tr", "en", "What you plan to do tomorrow, do today; what you plan to do today, do now. Everything can change in a moment — when, then, will you do it?"),
            ], src="Doha", src_hi="दोहा"),
            Q("Benjamin Franklin", "बेंजामिन फ्रैंकलिन", [
                ("main", "en", "Diligence is the mother of good luck."),
                ("tr", "hi", "परिश्रम ही सौभाग्य की जननी है।"),
            ], src="Poor Richard’s Almanack"),
            Q("Benjamin Franklin", "बेंजामिन फ्रैंकलिन", [
                ("main", "en", "Well done is better than well said."),
                ("tr", "hi", "अच्छा कहने से अच्छा करना बेहतर है।"),
            ], src="Poor Richard’s Almanack"),
            M("You don't have to feel like it. Start anyway, and let the feeling catch up.",
              "मन करे, यह ज़रूरी नहीं। शुरू कर दीजिए — मन पीछे-पीछे आ जाएगा।"),
            M("Small and daily beats big and someday.",
              "रोज़ का छोटा कदम, ‘किसी दिन’ के बड़े कदम से बेहतर है।"),
            M("Keep the promise you made to yourself this morning — that is where self-respect is built.",
              "सुबह ख़ुद से किया वादा निभाइए — आत्मसम्मान वहीं से बनता है।"),
            M("Shrink the habit until it fits into your worst day. Then don't skip it.",
              "आदत को इतना छोटा कर लीजिए कि वह आपके सबसे ख़राब दिन में भी समा जाए — फिर उसे मत छोड़िए।"),
            M("Discipline isn't a punishment. It's a favour you do for next month's you.",
              "अनुशासन सज़ा नहीं है; यह अगले महीने वाले ‘आप’ पर किया गया एहसान है।"),
            M("The day you least want to show up is the day your streak is really made of.",
              "जिस दिन सबसे कम मन करे, असली स्ट्रीक उसी दिन से बनती है।"),
            M("Tick today's box. Tomorrow will only ask for one more.",
              "आज का टिक लगाइए। कल बस एक और माँगेगा।"),
        ],
    },
    {
        "slug": "study-exams",
        "name": "Study & Exams", "name_hi": "पढ़ाई और परीक्षा",
        "title": "Study & Exam Motivation Quotes in English & Hindi | पढ़ाई के लिए सुविचार – Momentum",
        "desc": "Motivational quotes for students and exam preparation: Bhagavad Gita 2.47, Vrind’s doha on practice, Confucius, Dr. A. P. J. Abdul Kalam and more, with Hindi. पढ़ाई और परीक्षा के लिए प्रेरक सुविचार।",
        "h1": "Study & Exam Motivation Quotes", "h1_hi": "पढ़ाई और परीक्षा के लिए सुविचार",
        "card": "For exam season: effort over results, practice, and big dreams.",
        "card_hi": "परीक्षा के दिनों के लिए: फल से ज़्यादा कर्म, अभ्यास और बड़े सपने।",
        "intro": "Exam season tests more than what you know — it tests how steadily you can keep going. These study motivation quotes for students include Bhagavad Gita 2.47 on effort over results, Vrind's famous doha on practice, Confucius on thinking while you learn, and Dr. A. P. J. Abdul Kalam on dreaming big. Read one before you open your books.",
        "intro_hi": "परीक्षा का मौसम सिर्फ़ यह नहीं परखता कि आप क्या जानते हैं, बल्कि यह भी कि आप कितनी लगन से टिके रहते हैं। छात्रों के लिए इन सुविचारों में फल की चिंता छोड़कर कर्म पर ध्यान देने वाला गीता का श्लोक 2.47, अभ्यास पर वृंद का प्रसिद्ध दोहा, सीखने के साथ सोचने पर कन्फ़्यूशियस, और बड़े सपनों पर डॉ. ए. पी. जे. अब्दुल कलाम के विचार शामिल हैं। किताबें खोलने से पहले एक सुविचार पढ़िए।",
        "practice": "Write today's quote at the top of your notebook, put your phone in another room, and start a 25-minute focus block in Momentum. Finish two blocks before you check messages.",
        "practice_hi": "आज का सुविचार अपनी कॉपी के ऊपर लिखिए, फ़ोन दूसरे कमरे में रखिए और Momentum में 25 मिनट का फ़ोकस ब्लॉक शुरू कीजिए। मैसेज देखने से पहले दो ब्लॉक पूरे कीजिए।",
        "quotes": [
            Q(GITA[0], GITA[1], [
                ("orig", "sa", "कर्मण्येवाधिकारस्ते मा फलेषु कदाचन।\nमा कर्मफलहेतुर्भूर्मा ते सङ्गोऽस्त्वकर्मणि॥"),
                ("tr", "en", "Your right is to the work alone, never to its fruits. Do not let results be your motive, and do not cling to inaction."),
                ("tr", "hi", "तुम्हारा अधिकार केवल कर्म पर है, उसके फल पर कभी नहीं। न फल को अपने कर्म का कारण बनाओ, और न ही कर्म न करने में तुम्हारी आसक्ति हो।"),
            ], src="Chapter 2, verse 47", src_hi="अध्याय 2, श्लोक 47"),
            Q("Vrind", "वृंद", [
                ("orig", "hi", "करत-करत अभ्यास के, जड़मति होत सुजान।\nरसरी आवत जात ते, सिल पर परत निसान॥"),
                ("tr", "en", "With constant practice even a slow mind becomes wise — just as a rope, rubbing back and forth, wears a mark into stone."),
            ], src="Doha", src_hi="दोहा"),
            Q("Confucius", "कन्फ़्यूशियस", [
                ("main", "en", "Learning without thought is labour lost; thought without learning is perilous."),
                ("tr", "hi", "बिना चिंतन के सीखना व्यर्थ श्रम है; और बिना सीखे चिंतन करना ख़तरनाक है।"),
            ], src="Analects, Book II (tr. James Legge)"),
            Q("Confucius", "कन्फ़्यूशियस", [
                ("main", "en", "The mechanic, who wishes to do his work well, must first sharpen his tools."),
                ("tr", "hi", "जो कारीगर अपना काम अच्छी तरह करना चाहता है, उसे पहले अपने औज़ार तेज़ करने चाहिए।"),
            ], src="Analects, Book XV (tr. James Legge)"),
            Q("Francis Bacon", "फ्रांसिस बेकन", [
                ("main", "en", "Reading maketh a full man; conference a ready man; and writing an exact man."),
                ("tr", "hi", "पढ़ना मनुष्य को परिपूर्ण बनाता है, चर्चा उसे तत्पर बनाती है, और लिखना उसे सटीक बनाता है।"),
            ], src="“Of Studies”, Essays (1625)"),
            Q("Henry Wadsworth Longfellow", "हेनरी वड्सवर्थ लॉन्गफ़ेलो", [
                ("main", "en", "The heights by great men reached and kept\nWere not attained by sudden flight,\nBut they, while their companions slept,\nWere toiling upward in the night."),
                ("tr", "hi", "महान लोगों ने जो ऊँचाइयाँ पाईं और बनाए रखीं,\nवे अचानक की उड़ान से नहीं मिलीं;\nजब उनके साथी सोते थे,\nवे रात में ऊपर की ओर परिश्रम करते रहे।"),
            ], src="“The Ladder of St. Augustine”"),
            Q("A. P. J. Abdul Kalam", "डॉ. ए. पी. जे. अब्दुल कलाम", [
                ("main", "en", "Dream, dream, dream. Dreams transform into thoughts and thoughts result in action."),
                ("tr", "hi", "सपने देखो, सपने देखो, सपने देखो। सपने विचारों में बदलते हैं और विचार कर्म में।"),
            ], src="Ignited Minds (2002)"),
            Q("Abraham Lincoln", "अब्राहम लिंकन", [
                ("main", "en", "Always bear in mind that your own resolution to succeed is more important than any other one thing."),
                ("tr", "hi", "हमेशा याद रखो कि सफल होने का तुम्हारा अपना संकल्प किसी भी दूसरी चीज़ से ज़्यादा महत्वपूर्ण है।"),
            ], src="Letter to Isham Reavis, 1855"),
            Q("Henry David Thoreau", "हेनरी डेविड थोरो", [
                ("main", "en", "If one advances confidently in the direction of his dreams, and endeavors to live the life which he has imagined, he will meet with a success unexpected in common hours."),
                ("tr", "hi", "यदि कोई आत्मविश्वास के साथ अपने सपनों की दिशा में बढ़े, और उस जीवन को जीने का प्रयास करे जिसकी उसने कल्पना की है, तो उसे ऐसी सफलता मिलेगी जिसकी आम दिनों में उम्मीद नहीं होती।"),
            ], src="Walden (1854)"),
            M("One focused hour beats four distracted ones.",
              "एक घंटे की एकाग्र पढ़ाई, चार घंटे की भटकी हुई पढ़ाई से बेहतर है।"),
            M("Revise today what you learned yesterday — memory is built by returning.",
              "कल जो पढ़ा, आज उसे दोहराइए — याददाश्त बार-बार लौटने से बनती है।"),
            M("The syllabus looks huge from far away. Up close, it is just the next chapter.",
              "दूर से सिलेबस पहाड़ लगता है; पास से देखें तो बस अगला अध्याय है।"),
            M("Mock tests are not judgments. They are maps of what to study next.",
              "मॉक टेस्ट फ़ैसला नहीं, नक्शा है — वह बताता है कि आगे क्या पढ़ना है।"),
            M("Marks measure one day. The habit of studying lasts a lifetime.",
              "अंक एक दिन का हिसाब हैं; पढ़ने की आदत जीवन भर साथ रहती है।"),
            M("Put the phone in another room, set 25 minutes, and begin. That's the whole trick.",
              "फ़ोन दूसरे कमरे में रखिए, 25 मिनट सेट कीजिए और शुरू कीजिए — बस इतनी-सी तरकीब है।"),
        ],
    },
    {
        "slug": "fitness",
        "name": "Fitness & Health", "name_hi": "फ़िटनेस और सेहत",
        "title": "Fitness & Health Motivation Quotes in English & Hindi | फ़िटनेस सुविचार – Momentum",
        "desc": "Fitness and health motivation quotes with Hindi translations: Epictetus, the Bhagavad Gita on balance, Swami Vivekananda on strength, and simple workout reminders. फ़िटनेस और सेहत पर सुविचार।",
        "h1": "Fitness & Health Motivation Quotes", "h1_hi": "फ़िटनेस और सेहत पर सुविचार",
        "card": "Show up on ordinary days. Epictetus, the Gita, Vivekananda.",
        "card_hi": "साधारण दिनों में भी आइए — एपिक्टेटस, गीता, विवेकानंद।",
        "intro": "Fitness is built the same way as any habit: by showing up on ordinary days. These fitness and health quotes range from Epictetus — “the habit of running by running” — to the Bhagavad Gita on balance in food and sleep and Swami Vivekananda on the strength of young people, plus simple reminders of our own for days when a workout feels far away.",
        "intro_hi": "फ़िटनेस भी बाकी आदतों की तरह साधारण दिनों में लगातार आने से बनती है। इन सुविचारों में एपिक्टेटस का ‘दौड़ने की आदत दौड़ने से’ वाला विचार, भोजन और नींद में संतुलन पर भगवद्गीता, युवाओं की ताक़त पर स्वामी विवेकानंद, और उन दिनों के लिए हमारी अपनी छोटी-छोटी बातें हैं जब कसरत का मन न हो।",
        "practice": "Add one movement habit to Momentum — a 10-minute walk, 20 squats or a short stretch — and tick it every day. Small and repeatable beats heroic and rare.",
        "practice_hi": "Momentum में हलचल की एक आदत जोड़िए — 10 मिनट की सैर, 20 स्क्वैट या थोड़ा स्ट्रेच — और उसे रोज़ टिक कीजिए। छोटा और रोज़, बड़े और कभी-कभार से बेहतर है।",
        "quotes": [
            Q("Epictetus", "एपिक्टेटस", [
                ("main", "en", "Every habit and faculty is maintained and increased by the corresponding actions: the habit of walking by walking, the habit of running by running."),
                ("tr", "hi", "हर आदत और हर क्षमता उसी के अनुरूप कर्मों से बनी रहती है और बढ़ती है — चलने की आदत चलने से, दौड़ने की आदत दौड़ने से।"),
            ], src="Discourses, Book II, ch. 18 (tr. George Long)"),
            Q(GITA[0], GITA[1], [
                ("orig", "sa", "युक्ताहारविहारस्य युक्तचेष्टस्य कर्मसु।\nयुक्तस्वप्नावबोधस्य योगो भवति दुःखहा॥"),
                ("tr", "en", "For one who is moderate in eating and recreation, balanced in effort at work, and regular in sleep and waking, yoga becomes the remover of sorrow."),
                ("tr", "hi", "जो आहार-विहार में संयमित है, कर्मों में संतुलित प्रयास करता है और सोने-जागने में नियमित है, उसके लिए योग दुखों को दूर करने वाला बन जाता है।"),
            ], src="Chapter 6, verse 17", src_hi="अध्याय 6, श्लोक 17"),
            Q("Swami Vivekananda", "स्वामी विवेकानंद", [
                ("main", "en", "You will be nearer to Heaven through football than through the study of the Gita… You will understand the Gita better with your biceps, your muscles, a little stronger."),
                ("tr", "hi", "गीता पढ़ने की अपेक्षा फ़ुटबॉल खेलकर तुम स्वर्ग के अधिक निकट पहुँचोगे… तुम्हारी भुजाएँ और मांसपेशियाँ थोड़ी और मज़बूत होंगी, तो तुम गीता को बेहतर समझोगे।"),
            ], src="Lectures from Colombo to Almora"),
            Q("John F. Kennedy", "जॉन एफ़. कैनेडी", [
                ("main", "en", "Physical fitness is not only one of the most important keys to a healthy body, it is the basis of dynamic and creative intellectual activity."),
                ("tr", "hi", "शारीरिक फ़िटनेस न केवल स्वस्थ शरीर की सबसे अहम कुंजियों में से एक है, बल्कि सक्रिय और रचनात्मक बौद्धिक गतिविधि का आधार भी है।"),
            ], src="“The Soft American”, Sports Illustrated (1960)"),
            Q("Aristotle", "अरस्तू", [
                ("main", "en", "For one swallow does not make a summer, nor does one day; and so too one day, or a short time, does not make a man blessed and happy."),
                ("tr", "hi", "एक अबाबील के आने से गर्मी नहीं आ जाती, न ही एक दिन से; वैसे ही एक दिन या थोड़ा-सा समय किसी मनुष्य को धन्य और सुखी नहीं बना देता।"),
            ], src="Nicomachean Ethics, Book I (tr. W. D. Ross)"),
            M("A ten-minute walk still counts. Count it.",
              "दस मिनट की सैर भी गिनती में आती है — उसे गिनिए।"),
            M("Train for the body you want to live in at sixty, not just the one you want to show off at twenty.",
              "सिर्फ़ बीस की उम्र में दिखाने वाले शरीर के लिए नहीं, साठ की उम्र में जीने लायक शरीर के लिए मेहनत कीजिए।"),
            M("Rest is part of the plan, not a break from it.",
              "आराम योजना का हिस्सा है, योजना से छुट्टी नहीं।"),
            M("Lay out your shoes the night before. Tomorrow's you will thank you.",
              "जूते रात में ही निकालकर रख दीजिए — कल सुबह वाले ‘आप’ शुक्रिया कहेंगे।"),
            M("You don't have to love every workout. You just have to start it.",
              "हर वर्कआउट से प्यार होना ज़रूरी नहीं; बस उसे शुरू करना ज़रूरी है।"),
            M("Water, sleep, movement — the boring basics build strong bodies.",
              "पानी, नींद, हलचल — यही साधारण बातें मज़बूत शरीर बनाती हैं।"),
            M("Progress in fitness is quiet: one more step, one more rep, one more day.",
              "फ़िटनेस में तरक्की चुपचाप होती है: एक कदम और, एक बार और, एक दिन और।"),
            M("Measure yourself against last month's you. That's the only fair race.",
              "ख़ुद को पिछले महीने वाले ‘आप’ से नापिए — यही इकलौती बराबरी की दौड़ है।"),
            M("Stretch for five minutes after you wake up, and your body starts the day on your side.",
              "सुबह उठकर पाँच मिनट स्ट्रेच कीजिए — शरीर दिन की शुरुआत आपके साथ करेगा।"),
        ],
    },
    {
        "slug": "good-morning",
        "name": "Good Morning", "name_hi": "सुप्रभात",
        "title": "Good Morning Motivational Quotes in English & Hindi | सुप्रभात सुविचार – Momentum",
        "desc": "Good morning motivational quotes in English and Hindi — Marcus Aurelius, Benjamin Franklin, Seneca, Emerson and more. Perfect for a WhatsApp good morning message. सुप्रभात सुविचार हिन्दी में।",
        "h1": "Good Morning Motivational Quotes", "h1_hi": "सुप्रभात सुविचार",
        "card": "Start the day well — and send a good-morning message that says something.",
        "card_hi": "दिन की अच्छी शुरुआत — और ऐसा सुप्रभात संदेश जिसमें कुछ बात हो।",
        "intro": "How you start the morning often decides how the day goes. These good morning motivational quotes in English and Hindi — from Marcus Aurelius, Benjamin Franklin, Seneca, Emerson and more — make a WhatsApp good-morning message that actually says something. Share one with a friend, or keep it for yourself.",
        "intro_hi": "सुबह की शुरुआत अक्सर तय करती है कि दिन कैसा जाएगा। मार्कस ऑरेलियस, बेंजामिन फ्रैंकलिन, सेनेका, इमर्सन और अन्य के ये सुप्रभात सुविचार — अंग्रेज़ी और हिन्दी में — WhatsApp पर ऐसे गुड मॉर्निंग संदेश के लिए बढ़िया हैं जिसमें सच में कुछ बात हो। किसी दोस्त को भेजिए, या अपने लिए रख लीजिए।",
        "practice": "Turn on Momentum's optional morning reminder to start the day with a quote. Read it, drink a glass of water, and tick off one small habit before you open social media.",
        "practice_hi": "दिन की शुरुआत एक सुविचार से करने के लिए Momentum की वैकल्पिक सुबह वाली याद चालू कीजिए। उसे पढ़िए, एक गिलास पानी पीजिए, और सोशल मीडिया खोलने से पहले एक छोटी आदत टिक कीजिए।",
        "quotes": [
            Q("Marcus Aurelius", "मार्कस ऑरेलियस", [
                ("main", "en", "In the morning when thou risest unwillingly, let this thought be present — I am rising to the work of a human being."),
                ("tr", "hi", "सुबह जब उठने का मन न हो, तो यह विचार मन में रखो — मैं एक मनुष्य का काम करने के लिए उठ रहा हूँ।"),
            ], src="Meditations, Book V (tr. George Long)"),
            Q("Benjamin Franklin", "बेंजामिन फ्रैंकलिन", [
                ("main", "en", "Early to bed and early to rise, makes a man healthy, wealthy, and wise."),
                ("tr", "hi", "जल्दी सोना और जल्दी उठना मनुष्य को स्वस्थ, समृद्ध और समझदार बनाता है।"),
            ], src="Poor Richard’s Almanack"),
            Q("Benjamin Franklin", "बेंजामिन फ्रैंकलिन", [
                ("main", "en", "Plough deep while sluggards sleep, and you shall have corn to sell and to keep."),
                ("tr", "hi", "जब आलसी सो रहे हों, तब गहरी जुताई करो — तुम्हारे पास बेचने और रखने, दोनों के लिए अनाज होगा।"),
            ], src="The Way to Wealth (1758)"),
            Q("Seneca", "सेनेका", [
                ("main", "en", "Hold every hour in your grasp. Lay hold of today's task, and you will not need to depend so much upon tomorrow's."),
                ("tr", "hi", "हर घंटे को कसकर थामे रखो। आज के काम को पकड़ लो, तो तुम्हें कल पर इतना निर्भर नहीं रहना पड़ेगा।"),
            ], src="Letters to Lucilius, Letter 1 (tr. Richard M. Gummere)"),
            Q("Plato", "प्लेटो", [
                ("main", "en", "The beginning is the most important part of any work."),
                ("tr", "hi", "शुरुआत किसी भी काम का सबसे महत्वपूर्ण हिस्सा होती है।"),
            ], src="Republic, Book II (tr. Benjamin Jowett)"),
            Q("Horace", "होरेस", [
                ("orig", "la", "Dimidium facti qui coepit habet: sapere aude, incipe."),
                ("tr", "en", "He who has begun is half done. Dare to be wise — begin!"),
                ("tr", "hi", "जिसने शुरुआत कर दी, उसका आधा काम हो गया। समझदार बनने का साहस करो — शुरू करो!"),
            ], src="Epistles, Book I, 2"),
            Q("Ralph Waldo Emerson", "राल्फ़ वाल्डो इमर्सन", [
                ("main", "en", "Write it on your heart that every day is the best day in the year."),
                ("tr", "hi", "अपने दिल पर लिख लो कि हर दिन साल का सबसे अच्छा दिन है।"),
            ], src="“Works and Days”, Society and Solitude (1870)"),
            Q("Henry Wadsworth Longfellow", "हेनरी वड्सवर्थ लॉन्गफ़ेलो", [
                ("main", "en", "Let us, then, be up and doing,\nWith a heart for any fate;\nStill achieving, still pursuing,\nLearn to labor and to wait."),
                ("tr", "hi", "तो आओ, उठें और कर्म में लगें,\nहर हालात के लिए दिल तैयार रखें;\nपाते रहें, प्रयास करते रहें,\nपरिश्रम करना और प्रतीक्षा करना सीखें।"),
            ], src="“A Psalm of Life”"),
            M("Give the first hour to yourself before you give the day to everyone else.",
              "दिन सबको देने से पहले, पहला घंटा ख़ुद को दीजिए।"),
            M("Before you check the world, check in with yourself.",
              "दुनिया की ख़बर लेने से पहले, ख़ुद की ख़बर लीजिए।"),
            M("A glass of water, a few deep breaths, one clear goal. Good morning.",
              "एक गिलास पानी, कुछ गहरी साँसें, एक साफ़ लक्ष्य — सुप्रभात।"),
            M("Yesterday is finished. Today only needs one honest effort from you.",
              "कल बीत गया। आज को आपसे बस एक सच्ची कोशिश चाहिए।"),
            M("The alarm is not your enemy. It's the first promise of the day.",
              "अलार्म आपका दुश्मन नहीं, दिन का पहला वादा है।"),
            M("Yesterday's streak is a reason to show up today, not a reason to relax.",
              "कल की स्ट्रीक आज आने की वजह है, आराम करने की नहीं।"),
        ],
    },
    {
        "slug": "focus",
        "name": "Focus & Concentration", "name_hi": "एकाग्रता",
        "title": "Focus & Concentration Quotes in English & Hindi | एकाग्रता पर सुविचार – Momentum",
        "desc": "Focus and concentration quotes with Hindi translations: Swami Vivekananda’s “take up one idea”, the Gita on the wandering mind, Seneca, Kipling and more. एकाग्रता पर प्रेरक सुविचार।",
        "h1": "Focus & Concentration Quotes", "h1_hi": "एकाग्रता पर सुविचार",
        "card": "One idea, one task, 25 minutes. Vivekananda, the Gita, Seneca.",
        "card_hi": "एक विचार, एक काम, 25 मिनट — विवेकानंद, गीता, सेनेका।",
        "intro": "Concentration is rare and valuable — and it can be trained. These focus and concentration quotes include Swami Vivekananda's advice to take up one idea, the Bhagavad Gita on bringing the wandering mind back, Seneca on trying to be everywhere at once, and Rudyard Kipling's “unforgiving minute”. Pair them with a 25-minute focus block and see what one quiet session can do.",
        "intro_hi": "एकाग्रता दुर्लभ और कीमती है — और इसका अभ्यास किया जा सकता है। इन सुविचारों में ‘एक विचार को अपनाओ’ वाली स्वामी विवेकानंद की सीख, भटकते मन को वापस लाने पर भगवद्गीता, एक साथ हर जगह होने की कोशिश पर सेनेका, और रुडयार्ड किपलिंग का ‘बेरहम एक मिनट’ शामिल है। इन्हें 25 मिनट के फ़ोकस ब्लॉक के साथ आज़माइए।",
        "practice": "Choose one task, open Momentum's focus timer and run a single 25-minute block. When your mind wanders — it will — just bring it back. That return is the practice.",
        "practice_hi": "एक काम चुनिए, Momentum का फ़ोकस टाइमर खोलिए और 25 मिनट का एक ब्लॉक चलाइए। मन भटकेगा — तब उसे बस वापस ले आइए। यही लौटना असली अभ्यास है।",
        "quotes": [
            Q("Swami Vivekananda", "स्वामी विवेकानंद", [
                ("main", "en", "Take up one idea. Make that one idea your life — think of it, dream of it, live on that idea."),
                ("tr", "hi", "एक विचार को अपनाओ। उसी एक विचार को अपना जीवन बना लो — उसी के बारे में सोचो, उसी के सपने देखो, उसी विचार को जियो।"),
            ], src="Raja Yoga"),
            Q(GITA[0], GITA[1], [
                ("orig", "sa", "यतो यतो निश्चरति मनश्चञ्चलमस्थिरम्।\nततस्ततो नियम्यैतदात्मन्येव वशं नयेत्॥"),
                ("tr", "en", "Wherever the restless, unsteady mind wanders off, draw it back from there and bring it under the control of the Self."),
                ("tr", "hi", "यह चंचल और अस्थिर मन जहाँ-जहाँ भटके, वहाँ-वहाँ से उसे रोककर आत्मा के वश में ले आओ।"),
            ], src="Chapter 6, verse 26", src_hi="अध्याय 6, श्लोक 26"),
            Q("Seneca", "सेनेका", [
                ("orig", "la", "Nusquam est qui ubique est."),
                ("main", "en", "Everywhere means nowhere."),
                ("tr", "hi", "हर जगह होने का मतलब है कहीं न होना।"),
            ], src="Letters to Lucilius, Letter 2 (tr. Richard M. Gummere)"),
            Q("Marcus Aurelius", "मार्कस ऑरेलियस", [
                ("main", "en", "Occupy thyself with few things, says the philosopher, if thou wouldst be tranquil."),
                ("tr", "hi", "दार्शनिक कहता है — यदि शांत रहना चाहते हो, तो थोड़े-से कामों में ही लगो।"),
            ], src="Meditations, Book IV (tr. George Long)"),
            Q("Rudyard Kipling", "रुडयार्ड किपलिंग", [
                ("main", "en", "If you can fill the unforgiving minute\nWith sixty seconds’ worth of distance run,\nYours is the Earth and everything that’s in it"),
                ("tr", "hi", "अगर तुम उस बेरहम एक मिनट को\nसाठ सेकंड की पूरी दौड़ से भर सको,\nतो यह धरती और इसमें जो कुछ है, सब तुम्हारा है"),
            ], src="“If—” (1910)"),
            Q("Seneca", "सेनेका", [
                ("main", "en", "It is not that we have a short space of time, but that we waste much of it."),
                ("tr", "hi", "बात यह नहीं कि हमारे पास समय कम है; बात यह है कि हम उसका बहुत-सा हिस्सा गँवा देते हैं।"),
            ], src="On the Shortness of Life (tr. John W. Basore)"),
            Q("Benjamin Franklin", "बेंजामिन फ्रैंकलिन", [
                ("main", "en", "Lost time is never found again."),
                ("tr", "hi", "खोया हुआ समय फिर कभी नहीं मिलता।"),
            ], src="Poor Richard’s Almanack"),
            M("Twenty-five minutes. One task. Phone face down. Go.",
              "पच्चीस मिनट। एक काम। फ़ोन उल्टा। शुरू।"),
            M("Focus is a muscle. Every session you finish makes the next one easier.",
              "एकाग्रता एक मांसपेशी है — हर पूरा किया गया सेशन अगले को आसान बनाता है।"),
            M("A full day is not the same as a useful one. Pick the one task that matters.",
              "भरा हुआ दिन और काम का दिन एक नहीं होते — वह एक काम चुनिए जो सच में मायने रखता है।"),
            M("When your mind wanders, don't scold it. Just bring it back — again and again.",
              "मन भटके तो उसे डाँटिए मत; बस वापस ले आइए — बार-बार।"),
            M("Close the tabs you don't need — in the browser and in your head.",
              "जो टैब काम के नहीं, उन्हें बंद कीजिए — ब्राउज़र में भी और दिमाग़ में भी।"),
            M("Focused work feels slow while you're in it, and fast when you look back.",
              "एकाग्र होकर किया गया काम करते समय धीमा लगता है, पर पीछे मुड़कर देखें तो तेज़।"),
            M("Finish the block, then take the break. Both are part of the work.",
              "पहले ब्लॉक पूरा कीजिए, फिर ब्रेक लीजिए — दोनों काम का हिस्सा हैं।"),
        ],
    },
    {
        "slug": "never-give-up",
        "name": "Never Give Up", "name_hi": "हार मत मानो",
        "title": "Never Give Up Quotes in English & Hindi | हार मत मानो सुविचार – Momentum",
        "desc": "Never give up quotes with Hindi: Swami Vivekananda’s “Arise, awake”, Kabir on patience, Thiruvalluvar, Churchill, Tagore and Gandhi. Share on WhatsApp. हार मत मानो — प्रेरक सुविचार।",
        "h1": "Never Give Up Quotes", "h1_hi": "हार मत मानो सुविचार",
        "card": "For starting again. Vivekananda, Kabir, Thiruvalluvar, Tagore.",
        "card_hi": "दोबारा शुरू करने के लिए — विवेकानंद, कबीर, तिरुवल्लुवर, टैगोर।",
        "intro": "Everyone falls off sometimes. What matters is how quickly you get back on. These never-give-up quotes bring together Swami Vivekananda's “Arise, awake”, Kabir on patience, Thiruvalluvar's faith in effort, Churchill, Tagore, Gandhi and others — for the days when starting again feels harder than starting the first time.",
        "intro_hi": "कभी न कभी हर कोई गिरता है। मायने यह रखता है कि आप कितनी जल्दी फिर से उठते हैं। इन सुविचारों में स्वामी विवेकानंद का ‘उठो, जागो’, धैर्य पर कबीर, परिश्रम पर तिरुवल्लुवर का भरोसा, चर्चिल, टैगोर, गांधी और अन्य शामिल हैं — उन दिनों के लिए जब दोबारा शुरू करना पहली बार से भी मुश्किल लगे।",
        "practice": "Lost a streak? That's normal — in Momentum a missed day simply resets the count. Open the app, tick one habit today, and you're back at day one. Every long streak started there.",
        "practice_hi": "स्ट्रीक टूट गई? यह आम बात है — Momentum में एक दिन छूटने पर गिनती बस फिर से शुरू होती है। ऐप खोलिए, आज एक आदत टिक कीजिए, और आप फिर से पहले दिन पर हैं। हर लंबी स्ट्रीक वहीं से शुरू हुई थी।",
        "quotes": [
            Q("Swami Vivekananda", "स्वामी विवेकानंद", [
                ("main", "en", "Arise, awake, and stop not till the goal is reached."),
                ("tr", "hi", "उठो, जागो, और तब तक मत रुको जब तक लक्ष्य प्राप्त न हो जाए।"),
            ], src="after the Katha Upanishad", src_hi="कठोपनिषद् से प्रेरित"),
            Q("Kabir", "कबीर", [
                ("orig", "hi", "धीरे-धीरे रे मना, धीरे सब कुछ होय।\nमाली सींचे सौ घड़ा, ऋतु आए फल होय॥"),
                ("tr", "en", "Slowly, slowly, O mind — everything happens in its own time. The gardener may pour a hundred pots of water, but the fruit comes only in its season."),
            ], src="Doha", src_hi="दोहा"),
            Q("Thiruvalluvar", "तिरुवल्लुवर", [
                ("orig", "ta", "தெய்வத்தான் ஆகா தெனினும் முயற்சிதன்\nமெய்வருத்தக் கூலி தரும்."),
                ("tr", "en", "Even when fate does not allow success, effort still pays the wages of your labour."),
                ("tr", "hi", "भाग्य साथ न दे, तब भी परिश्रम अपनी मेहनत की मज़दूरी ज़रूर देता है।"),
            ], src="Tirukkural, 619", src_hi="तिरुक्कुरल, 619"),
            Q("Winston Churchill", "विंस्टन चर्चिल", [
                ("main", "en", "Never give in, never give in, never, never, never, never — in nothing, great or small, large or petty — never give in except to convictions of honour and good sense."),
                ("tr", "hi", "कभी हार मत मानो, कभी हार मत मानो, कभी नहीं, कभी नहीं, कभी नहीं — किसी भी बात में, बड़ी हो या छोटी — सम्मान और विवेक के सिवा किसी के आगे हार मत मानो।"),
            ], src="Speech at Harrow School, 1941"),
            Q("Mahatma Gandhi", "महात्मा गांधी", [
                ("main", "en", "Strength does not come from physical capacity. It comes from an indomitable will."),
                ("tr", "hi", "शक्ति शारीरिक क्षमता से नहीं आती। वह अदम्य इच्छाशक्ति से आती है।"),
            ], src="“The Doctrine of the Sword”, Young India (1920)"),
            Q("Samuel Johnson", "सैमुअल जॉनसन", [
                ("main", "en", "Great works are performed, not by strength, but perseverance."),
                ("tr", "hi", "महान कार्य ताक़त से नहीं, बल्कि लगन से पूरे होते हैं।"),
            ], src="Rasselas (1759)"),
            Q("Epictetus", "एपिक्टेटस", [
                ("main", "en", "No great thing is produced suddenly, since not even the grape or the fig is."),
                ("tr", "hi", "कोई भी महान चीज़ अचानक पैदा नहीं होती — अंगूर या अंजीर भी नहीं।"),
            ], src="Discourses, Book I, ch. 15 (tr. George Long)"),
            Q("Rabindranath Tagore", "रवींद्रनाथ टैगोर", [
                ("main", "en", "Let me not pray to be sheltered from dangers but to be fearless in facing them."),
                ("tr", "hi", "मैं यह प्रार्थना न करूँ कि मुझे ख़तरों से बचाया जाए, बल्कि यह कि मैं निडर होकर उनका सामना करूँ।"),
            ], src="Fruit-Gathering (1916)"),
            Q("Samuel Beckett", "सैमुअल बेकेट", [
                ("main", "en", "Ever tried. Ever failed. No matter. Try again. Fail again. Fail better."),
                ("tr", "hi", "कोशिश की। नाकाम रहे। कोई बात नहीं। फिर कोशिश करो। फिर नाकाम हो। बेहतर नाकाम हो।"),
            ], src="Worstward Ho (1983)"),
            Q("William Ernest Henley", "विलियम अर्नेस्ट हेनली", [
                ("main", "en", "I am the master of my fate,\nI am the captain of my soul."),
                ("tr", "hi", "मैं अपने भाग्य का स्वामी हूँ,\nमैं अपनी आत्मा का कप्तान हूँ।"),
            ], src="“Invictus” (1875)"),
            M("A broken streak is not a broken you. Start again tomorrow at day one.",
              "टूटी स्ट्रीक का मतलब टूटे हुए आप नहीं। कल फिर पहले दिन से शुरू कीजिए।"),
            M("Day one again is still better than day zero forever.",
              "फिर से पहला दिन, हमेशा के शून्य दिन से बेहतर है।"),
            M("When it feels too hard, shrink the step — but take it.",
              "जब बहुत मुश्किल लगे, कदम छोटा कर लीजिए — पर उठाइए ज़रूर।"),
            M("The comeback starts with one small, unglamorous step.",
              "वापसी एक छोटे, साधारण-से कदम से शुरू होती है।"),
        ],
    },
]
