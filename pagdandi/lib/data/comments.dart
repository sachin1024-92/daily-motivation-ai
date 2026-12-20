import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/data/people.dart';

/// Comments on the hardcoded outings, by activity id, oldest first. Most
/// recent outings have a few, some have none, and a couple of the big days
/// of the year still carry the conversation they started.
final Map<String, List<Comment>> kComments =
    Map<String, List<Comment>>.unmodifiable(<String, List<Comment>>{
      // Tara's outings.
      'a-tara-021': <Comment>[
        Comment(
          id: 'c-001',
          personId: 'arjun',
          text: 'Told you the sunrise was worth the alarm.',
          at: DateTime(2026, 5, 13, 20, 0),
        ),
        Comment(
          id: 'c-002',
          personId: 'gauri',
          text: 'Chaukhamba at sunrise. I am not jealous at all.',
          at: DateTime(2026, 5, 13, 21, 15),
        ),
      ],
      'a-tara-031': <Comment>[
        Comment(
          id: 'c-003',
          personId: 'gauri',
          text: 'Soaked through and grinning, I can tell from here.',
          at: DateTime(2026, 7, 18, 13, 0),
        ),
        Comment(
          id: 'c-004',
          personId: 'kabir',
          text: 'We will be back for the rest of that loop.',
          at: DateTime(2026, 7, 18, 14, 20),
        ),
      ],
      'a-tara-033': <Comment>[
        Comment(
          id: 'c-005',
          personId: 'gauri',
          text: 'Were the waterfalls blowing backwards up the cliff?',
          at: DateTime(2026, 7, 26, 8, 0),
        ),
        Comment(
          id: 'c-006',
          personId: 'rohan',
          text: 'They were. Best day of the monsoon.',
          at: DateTime(2026, 7, 26, 9, 30),
        ),
      ],
      'a-tara-039': <Comment>[
        Comment(
          id: 'c-007',
          personId: 'tenzin',
          text: 'You did not stop once on the last stretch. Strong.',
          at: DateTime(2026, 8, 15, 18, 0),
        ),
        Comment(
          id: 'c-008',
          personId: 'meenal',
          text: 'Independence Day at the top of the road. Goosebumps.',
          at: DateTime(2026, 8, 15, 19, 30),
        ),
        Comment(
          id: 'c-009',
          personId: 'rohan',
          text: 'Respect. My lungs hurt just reading this.',
          at: DateTime(2026, 8, 15, 20, 45),
        ),
        Comment(
          id: 'c-010',
          personId: 'dev',
          text: 'Come to Dharamshala after the monsoon. The ridge is waiting.',
          at: DateTime(2026, 8, 16, 7, 10),
        ),
        Comment(
          id: 'c-011',
          personId: 'kabir',
          text: 'Still cannot feel my fingers. Worth it.',
          at: DateTime(2026, 8, 16, 9, 0),
        ),
      ],
      'a-tara-053': <Comment>[
        Comment(
          id: 'c-012',
          personId: 'ananya',
          text: 'Still dreaming about that ridge. Less about the leeches.',
          at: DateTime(2026, 11, 12, 19, 30),
        ),
        Comment(
          id: 'c-013',
          personId: 'nisha',
          text:
              'Clear views on Kudremukh in November. Some people have all the '
              'luck.',
          at: DateTime(2026, 11, 13, 8, 15),
        ),
        Comment(
          id: 'c-014',
          personId: 'arjun',
          text: 'That grassland is unreal. Adding it to my list.',
          at: DateTime(2026, 11, 13, 21, 0),
        ),
      ],
      'a-tara-054': <Comment>[
        Comment(
          id: 'c-015',
          personId: 'lakshmi',
          text:
              'Come back in April when the hills are full of flowering trees.',
          at: DateTime(2026, 11, 15, 13, 0),
        ),
        Comment(
          id: 'c-016',
          personId: 'nisha',
          text: 'Coonoor in November is unfair to the rest of us.',
          at: DateTime(2026, 11, 15, 18, 45),
        ),
        Comment(
          id: 'c-017',
          personId: kMeId,
          text: 'The tea at Kotagiri was worth every climb.',
          at: DateTime(2026, 11, 15, 20, 10),
        ),
      ],
      'a-tara-055': <Comment>[
        Comment(
          id: 'c-018',
          personId: 'omkar',
          text:
              'Panshet is fast this time of year. Try the singletrack on the '
              'dam side next time.',
          at: DateTime(2026, 11, 29, 12, 0),
        ),
        Comment(
          id: 'c-019',
          personId: 'kabir',
          text: 'Unfinished business, finished.',
          at: DateTime(2026, 11, 29, 12, 30),
        ),
      ],
      'a-tara-056': <Comment>[
        Comment(
          id: 'c-020',
          personId: 'gauri',
          text: 'It does get steeper. I have measured it with my lungs.',
          at: DateTime(2026, 12, 6, 13, 40),
        ),
        Comment(
          id: 'c-021',
          personId: 'meenal',
          text: 'She says this every December and then runs down.',
          at: DateTime(2026, 12, 6, 14, 5),
        ),
        Comment(
          id: 'c-022',
          personId: 'rohan',
          text: 'Missed this one. Next Sunday?',
          at: DateTime(2026, 12, 6, 14, 50),
        ),
        Comment(
          id: 'c-023',
          personId: kMeId,
          text: 'Next Sunday. Bring chikki from Lonavala.',
          at: DateTime(2026, 12, 6, 15, 30),
        ),
      ],
      'a-tara-057': <Comment>[
        Comment(
          id: 'c-024',
          personId: 'gauri',
          text: 'Without me? I see how it is.',
          at: DateTime(2026, 12, 7, 9, 10),
        ),
      ],
      'a-tara-058': <Comment>[
        Comment(
          id: 'c-025',
          personId: 'kabir',
          text: 'Same time Saturday? I will bring the good coffee this time.',
          at: DateTime(2026, 12, 9, 8, 5),
        ),
        Comment(
          id: 'c-026',
          personId: kMeId,
          text: 'Saturday is a family thing. Next week, promise.',
          at: DateTime(2026, 12, 9, 8, 40),
        ),
        Comment(
          id: 'c-027',
          personId: 'meenal',
          text: 'A flask. Kabir is finally growing up.',
          at: DateTime(2026, 12, 9, 19, 25),
        ),
      ],
      // Friends' outings.
      'a-arjun-003': <Comment>[
        Comment(
          id: 'c-028',
          personId: 'pema',
          text: 'Snow at the top already? Booking for January.',
          at: DateTime(2026, 12, 6, 18, 0),
        ),
        Comment(
          id: 'c-029',
          personId: 'dev',
          text: 'How deep was it above the last camp?',
          at: DateTime(2026, 12, 6, 19, 20),
        ),
        Comment(
          id: 'c-030',
          personId: 'arjun',
          text: 'Knee deep near the summit. Microspikes did the job.',
          at: DateTime(2026, 12, 6, 21, 5),
        ),
        Comment(
          id: 'c-031',
          personId: kMeId,
          text: 'Next winter, I am coming along.',
          at: DateTime(2026, 12, 7, 7, 45),
        ),
      ],
      'a-rohan-004': <Comment>[
        Comment(
          id: 'c-032',
          personId: 'meenal',
          text: 'Clear sky at Konkan Kada. Unfair.',
          at: DateTime(2026, 12, 5, 14, 30),
        ),
      ],
      'a-ananya-003': <Comment>[
        Comment(
          id: 'c-033',
          personId: 'nisha',
          text: 'My knees have filed a formal complaint.',
          at: DateTime(2026, 12, 5, 21, 10),
        ),
        Comment(
          id: 'c-034',
          personId: 'ananya',
          text: 'Mine too. Worth it.',
          at: DateTime(2026, 12, 5, 21, 25),
        ),
        Comment(
          id: 'c-035',
          personId: 'arjun',
          text: 'Big day. That descent from the peak is brutal.',
          at: DateTime(2026, 12, 6, 8, 30),
        ),
        Comment(
          id: 'c-036',
          personId: kMeId,
          text: 'In a day? You two are something else.',
          at: DateTime(2026, 12, 6, 9, 40),
        ),
      ],
      'a-kabir-004': <Comment>[
        Comment(
          id: 'c-037',
          personId: 'rohan',
          text: 'The climb back was shorter. I stand by it.',
          at: DateTime(2026, 12, 6, 13, 40),
        ),
        Comment(
          id: 'c-038',
          personId: kMeId,
          text: 'It was not.',
          at: DateTime(2026, 12, 6, 14, 30),
        ),
        Comment(
          id: 'c-039',
          personId: 'kabir',
          text: 'Thank you, Tara.',
          at: DateTime(2026, 12, 6, 15, 0),
        ),
      ],
      'a-zoya-003': <Comment>[
        Comment(
          id: 'c-040',
          personId: 'farhan',
          text: 'Best sunset in central India. I will argue with anyone.',
          at: DateTime(2026, 12, 6, 20, 15),
        ),
      ],
      'a-tenzin-003': <Comment>[
        Comment(
          id: 'c-041',
          personId: 'kabir',
          text: 'Butter tea weather. Miss it already.',
          at: DateTime(2026, 12, 10, 19, 0),
        ),
      ],
      'a-meenal-005': <Comment>[
        Comment(
          id: 'c-042',
          personId: kMeId,
          text: 'Tekdi without me? Next time wait for me.',
          at: DateTime(2026, 12, 11, 8, 5),
        ),
        Comment(
          id: 'c-043',
          personId: 'gauri',
          text: 'We did wait. For almost a minute.',
          at: DateTime(2026, 12, 11, 8, 20),
        ),
      ],
      'a-lakshmi-003': <Comment>[
        Comment(
          id: 'c-044',
          personId: kMeId,
          text: 'Frost on the tea. I can almost feel it from here.',
          at: DateTime(2026, 12, 11, 10, 40),
        ),
        Comment(
          id: 'c-045',
          personId: 'ananya',
          text: 'Gloves were not enough. Noted for January.',
          at: DateTime(2026, 12, 11, 13, 5),
        ),
      ],
      'a-farhan-003': <Comment>[
        Comment(
          id: 'c-046',
          personId: 'zoya',
          text: 'Say salaam to Abbu from me.',
          at: DateTime(2026, 12, 11, 12, 30),
        ),
      ],
      'a-dev-003': <Comment>[
        Comment(
          id: 'c-047',
          personId: kMeId,
          text: 'That wall with snow on it. Take me back.',
          at: DateTime(2026, 12, 11, 18, 20),
        ),
        Comment(
          id: 'c-048',
          personId: 'tenzin',
          text: 'Snow already? We had the first flurries in Leh this week.',
          at: DateTime(2026, 12, 11, 19, 5),
        ),
        Comment(
          id: 'c-049',
          personId: 'pema',
          text: 'I was up there last weekend. Colder now, I bet.',
          at: DateTime(2026, 12, 11, 20, 30),
        ),
      ],
      'a-gauri-004': <Comment>[
        Comment(
          id: 'c-050',
          personId: 'meenal',
          text: 'Good pace today. My legs disagree.',
          at: DateTime(2026, 12, 12, 7, 40),
        ),
      ],
      'a-joel-003': <Comment>[
        Comment(
          id: 'c-051',
          personId: 'lakshmi',
          text: 'Poi and the Mandovi at sunrise. Sounds about right.',
          at: DateTime(2026, 12, 12, 8, 30),
        ),
      ],
      'a-kabir-005': <Comment>[
        Comment(
          id: 'c-052',
          personId: 'rohan',
          text: 'Some of us were still asleep. Save me a plate of misal.',
          at: DateTime(2026, 12, 12, 8, 50),
        ),
        Comment(
          id: 'c-053',
          personId: kMeId,
          text: 'Without me. Next Saturday, I promise.',
          at: DateTime(2026, 12, 12, 9, 12),
        ),
      ],
    });
