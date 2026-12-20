import 'package:pagdandi/core/models.dart';

/// The people of the hardcoded world: the user and the friends, neighbours
/// and strangers whose outings fill the feed. Everyone here is fictional.

/// Id of the user, Tara Deshmukh of Pune.
const String kMeId = 'tara';

/// Everyone, the user first, then the cast in a fixed order. Screens read
/// them through `Demo`, never from here.
///
/// Hues step round the colour wheel by the golden angle, so neighbours in
/// the list never get look-alike avatars. Follower counts are what each
/// profile shows; the user's own match [kFollowerIds] and
/// [kInitialFollowingIds].
final List<Person> kPeople = List<Person>.unmodifiable(const <Person>[
  Person(
    id: kMeId,
    name: 'Tara Deshmukh',
    home: 'Pune',
    hue: 18,
    bio:
        'Desk job on weekdays, forts on weekends. I plan my whole year around '
        'the first monsoon rain.',
    sports: <Sport>[Sport.hike, Sport.ride, Sport.run],
    followers: 12,
    following: 13,
  ),
  Person(
    id: 'kabir',
    name: 'Kabir Mehta',
    home: 'Pune',
    hue: 156,
    bio:
        'Road bike, trail bike and a balcony that is mostly bikes. Sinhagad '
        'repeats every Saturday.',
    sports: <Sport>[Sport.ride, Sport.mtb],
    followers: 214,
    following: 163,
  ),
  Person(
    id: 'meenal',
    name: 'Meenal Patil',
    home: 'Pune',
    hue: 293,
    bio:
        'Fort trails, monsoon mud and the odd tekdi run. If it rained last '
        'night, I am out this morning.',
    sports: <Sport>[Sport.hike, Sport.run],
    followers: 187,
    following: 151,
  ),
  Person(
    id: 'rohan',
    name: 'Rohan Pinto',
    home: 'Mumbai',
    hue: 71,
    bio:
        'Mumbai local to the Sahyadri. Trek on Saturday, ride on Sunday, '
        'sleep through Monday.',
    sports: <Sport>[Sport.hike, Sport.ride],
    followers: 342,
    following: 298,
  ),
  Person(
    id: 'gauri',
    name: 'Gauri Kelkar',
    home: 'Pune',
    hue: 208,
    bio:
        'Taljai at dawn, Vetal on weekends, the occasional fort. Slowly '
        'getting faster.',
    sports: <Sport>[Sport.run, Sport.hike],
    followers: 96,
    following: 88,
  ),
  Person(
    id: 'ananya',
    name: 'Ananya Iyer',
    home: 'Bengaluru',
    hue: 346,
    bio:
        'I run before work and escape to the Western Ghats whenever the '
        'calendar allows.',
    sports: <Sport>[Sport.run, Sport.hike],
    followers: 158,
    following: 140,
  ),
  Person(
    id: 'arjun',
    name: 'Arjun Negi',
    home: 'Dehradun',
    hue: 123,
    bio:
        'Grew up in the hills above Dehradun. I lead treks in Garhwal through '
        'the season and walk for myself the rest of the year.',
    sports: <Sport>[Sport.hike],
    followers: 612,
    following: 205,
  ),
  Person(
    id: 'dev',
    name: 'Dev Thakur',
    home: 'Dharamshala',
    hue: 261,
    bio:
        'Trails above McLeod Ganj, on foot or on two wheels depending on the '
        'mud.',
    sports: <Sport>[Sport.hike, Sport.mtb],
    followers: 275,
    following: 190,
  ),
  Person(
    id: 'tenzin',
    name: 'Tenzin Dolma',
    home: 'Leh',
    hue: 38,
    bio:
        'Riding to Khardung La every summer since college. Ask me about '
        'acclimatising before you ask me about anything else.',
    sports: <Sport>[Sport.hike, Sport.ride],
    followers: 431,
    following: 122,
  ),
  Person(
    id: 'zoya',
    name: 'Zoya Khan',
    home: 'Bhopal',
    hue: 176,
    bio: 'Weekends in the Satpura, binoculars always in the bag.',
    sports: <Sport>[Sport.hike, Sport.ride],
    followers: 143,
    following: 167,
  ),
  Person(
    id: 'farhan',
    name: 'Farhan Qureshi',
    home: 'Jabalpur',
    hue: 313,
    bio: 'Marble Rocks before work, Pachmarhi on long weekends.',
    sports: <Sport>[Sport.ride, Sport.hike],
    followers: 77,
    following: 92,
  ),
  Person(
    id: 'joel',
    name: 'Joel Fernandes',
    home: 'Margao',
    hue: 91,
    bio: 'Goa by bicycle, one ferry at a time.',
    sports: <Sport>[Sport.ride],
    followers: 189,
    following: 110,
  ),
  Person(
    id: 'nisha',
    name: 'Nisha Kurup',
    home: 'Kochi',
    hue: 228,
    bio: 'Rain, tea estates and the Western Ghats, mostly in that order.',
    sports: <Sport>[Sport.hike, Sport.run],
    followers: 121,
    following: 133,
  ),
  Person(
    id: 'lakshmi',
    name: 'Lakshmi Narayanan',
    home: 'Coonoor',
    hue: 6,
    bio: 'Tea roads on the bike, shola trails on foot.',
    sports: <Sport>[Sport.ride, Sport.hike],
    followers: 98,
    following: 76,
  ),
  Person(
    id: 'vikram',
    name: 'Vikram Shekhawat',
    home: 'Jaipur',
    hue: 143,
    bio:
        'Aravalli dirt before the sun gets serious, high passes whenever I can '
        'get leave.',
    sports: <Sport>[Sport.ride, Sport.mtb],
    followers: 256,
    following: 180,
  ),
  Person(
    id: 'sana',
    name: 'Sana Shaikh',
    home: 'Nashik',
    hue: 281,
    bio: 'Working through the forts of the Sahyadri, one weekend at a time.',
    sports: <Sport>[Sport.hike],
    followers: 64,
    following: 71,
  ),
  Person(
    id: 'omkar',
    name: 'Omkar Jadhav',
    home: 'Satara',
    hue: 58,
    bio:
        'Kaas plateau when it flowers, mountain bike trails the rest of the '
        'year.',
    sports: <Sport>[Sport.mtb, Sport.hike],
    followers: 133,
    following: 120,
  ),
  Person(
    id: 'pema',
    name: 'Pema Wangchuk',
    home: 'Gangtok',
    hue: 196,
    bio:
        'I walk the hills of Sikkim and save up leave for the ones further '
        'away.',
    sports: <Sport>[Sport.hike],
    followers: 210,
    following: 145,
  ),
]);

/// The people the user follows when the app starts, in cast order.
const List<String> kInitialFollowingIds = <String>[
  'kabir',
  'meenal',
  'rohan',
  'gauri',
  'ananya',
  'arjun',
  'dev',
  'tenzin',
  'zoya',
  'farhan',
  'joel',
  'nisha',
  'lakshmi',
];

/// The people who follow the user, in cast order. Sana and Omkar follow her
/// although she does not follow them back yet.
const List<String> kFollowerIds = <String>[
  'kabir',
  'meenal',
  'rohan',
  'gauri',
  'ananya',
  'arjun',
  'dev',
  'zoya',
  'farhan',
  'joel',
  'sana',
  'omkar',
];
