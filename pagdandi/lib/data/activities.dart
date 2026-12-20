import 'package:pagdandi/core/models.dart';
import 'package:pagdandi/data/people.dart';

/// Every hardcoded outing: the user's whole 2026 and the recent outings of
/// the people around her. Distances, climbing and times are never written
/// here; they come from each route's geometry, so the feed, the stats and
/// Safarnama always agree.

/// Every hardcoded outing, newest first.
final List<Activity> kActivities = List<Activity>.unmodifiable(
  <Activity>[..._tara, ..._friends, ..._strangers]..sort(_newestFirst),
);

int _newestFirst(Activity a, Activity b) {
  final int byStart = b.start.compareTo(a.start);
  return byStart != 0 ? byStart : a.id.compareTo(b.id);
}

/// Tara's 2026, oldest first. A year with a desk job in Pune: weekday runs
/// and rides before work, forts and ghats at weekends, a trip every couple
/// of months on a long weekend, and the monsoon, which is her season.
final List<Activity> _tara = <Activity>[
  // January: cold mornings and the local hills.
  Activity(
    id: 'a-tara-001',
    personId: kMeId,
    tourId: 'sinhagad-climb',
    start: DateTime(2026, 1, 1, 7, 10),
    title: 'New year, same hill',
    caption:
        'Started the year the way we ended the last one, grinding up the ghat '
        'behind Kabir. Pithla bhakri at the top, of course.',
    companionIds: const <String>['kabir'],
    effort: 1.02,
    kudos: 21,
  ),
  Activity(
    id: 'a-tara-002',
    personId: kMeId,
    tourId: 'vetal-tekdi-run',
    start: DateTime(2026, 1, 6, 6, 5),
    caption:
        'Cold enough for gloves on the tekdi. Peacocks calling from the '
        'quarry.',
    effort: 1.0,
    kudos: 6,
  ),
  Activity(
    id: 'a-tara-003',
    personId: kMeId,
    tourId: 'sinhagad-trail',
    start: DateTime(2026, 1, 11, 6, 50),
    caption:
        'Haze over Khadakwasla and a queue for curd at the top. Gauri '
        'bargained, Meenal paid.',
    companionIds: const <String>['meenal', 'gauri'],
    effort: 0.95,
    kudos: 14,
  ),
  Activity(
    id: 'a-tara-004',
    personId: kMeId,
    tourId: 'katraj-sinhagad',
    start: DateTime(2026, 1, 24, 5, 30),
    title: 'Katraj to Sinhagad, at last',
    caption:
        'Head torches from the old tunnel, sunrise halfway along, and far more '
        'hills than anyone had promised. Rohan complained about every one.',
    companionIds: const <String>['meenal', 'rohan'],
    effort: 1.08,
    kudos: 27,
  ),
  Activity(
    id: 'a-tara-005',
    personId: kMeId,
    tourId: 'khadakwasla-spin',
    start: DateTime(2026, 1, 26, 7, 45),
    caption:
        'Republic Day spin. Flags on every chowk and the lake flat as glass.',
    companionIds: const <String>['kabir'],
    effort: 0.95,
    kudos: 9,
  ),
  // February: a long weekend on the Konkan coast.
  Activity(
    id: 'a-tara-006',
    personId: kMeId,
    tourId: 'taljai-run',
    start: DateTime(2026, 2, 4, 6, 0),
    caption: 'Gauri set the pace, I set the excuses.',
    companionIds: const <String>['gauri'],
    effort: 0.97,
    kudos: 7,
  ),
  Activity(
    id: 'a-tara-007',
    personId: kMeId,
    tourId: 'divar-island',
    start: DateTime(2026, 2, 13, 16, 30),
    title: 'Ferry to Divar',
    caption:
        'Ferry across from Ribandar with Joel, then quiet lanes past paddy '
        'and old chapels. Back across the river with the light going gold.',
    companionIds: const <String>['joel'],
    effort: 1.0,
    kudos: 16,
  ),
  Activity(
    id: 'a-tara-008',
    personId: kMeId,
    tourId: 'cabo-de-rama-ride',
    start: DateTime(2026, 2, 14, 6, 45),
    caption:
        'Rolling coast road to the fort at Cabo de Rama. Joel knows every '
        'bakery on the way and stopped at most of them.',
    companionIds: const <String>['joel'],
    effort: 1.03,
    kudos: 19,
  ),
  Activity(
    id: 'a-tara-009',
    personId: kMeId,
    tourId: 'gokarna-beaches',
    start: DateTime(2026, 2, 15, 7, 30),
    title: 'Headland to headland',
    caption:
        'Kudle to Paradise along the headlands. Too hot by mid-morning, so a '
        'long swim at Half Moon and a fishing boat back.',
    effort: 1.0,
    kudos: 17,
  ),
  Activity(
    id: 'a-tara-010',
    personId: kMeId,
    tourId: 'lavasa-ride',
    start: DateTime(2026, 2, 22, 6, 0),
    title: 'Lavasa the long way',
    caption:
        'Over Temghar and down to the lake town, then all of it again in '
        'reverse. The climb back from the dam is a different animal in the '
        'afternoon sun.',
    companionIds: const <String>['kabir'],
    effort: 1.05,
    kudos: 26,
  ),
  // March: Pachmarhi and the Marble Rocks over Gudi Padwa.
  Activity(
    id: 'a-tara-011',
    personId: kMeId,
    tourId: 'panshet-trail-ride',
    start: DateTime(2026, 3, 8, 7, 0),
    caption:
        'Dust, loose gravel and the backwaters low and blue. Kabir found '
        'every rut, I found the rest.',
    companionIds: const <String>['kabir'],
    effort: 1.0,
    kudos: 12,
  ),
  Activity(
    id: 'a-tara-012',
    personId: kMeId,
    tourId: 'bhedaghat',
    start: DateTime(2026, 3, 19, 8, 0),
    title: 'Marble Rocks',
    caption:
        'Farhan walked me along the gorge to Dhuandhar on Gudi Padwa morning. '
        'The marble looks wet even when it is bone dry.',
    companionIds: const <String>['farhan'],
    effort: 1.0,
    kudos: 15,
  ),
  Activity(
    id: 'a-tara-013',
    personId: kMeId,
    tourId: 'chauragarh',
    start: DateTime(2026, 3, 20, 5, 50),
    title: 'Steps to Chauragarh',
    caption:
        'Steps, steps and more steps in the dark, then sunrise over the '
        'Satpura with tridents heaped around the shrine.',
    companionIds: const <String>['zoya', 'farhan'],
    effort: 1.05,
    kudos: 22,
  ),
  Activity(
    id: 'a-tara-014',
    personId: kMeId,
    tourId: 'pachmarhi-loop',
    start: DateTime(2026, 3, 21, 7, 30),
    caption:
        'Easy loop of the viewpoints with Zoya naming every bird. Saw a '
        'paradise flycatcher and nearly rode into a ditch.',
    companionIds: const <String>['zoya'],
    effort: 0.95,
    kudos: 11,
  ),
  Activity(
    id: 'a-tara-015',
    personId: kMeId,
    tourId: 'dhoopgarh',
    start: DateTime(2026, 3, 21, 16, 30),
    title: 'Sunset at Dhoopgarh',
    caption:
        'Up for sunset on the highest point of the Satpura. The whole valley '
        'went orange, then blue, then very quiet.',
    companionIds: const <String>['zoya', 'farhan'],
    effort: 0.97,
    kudos: 24,
  ),
  Activity(
    id: 'a-tara-016',
    personId: kMeId,
    tourId: 'vetal-tekdi-run',
    start: DateTime(2026, 3, 29, 6, 45),
    companionIds: const <String>['gauri'],
    effort: 0.95,
    kudos: 6,
  ),
  // April: the heat, and a busy month at work.
  Activity(
    id: 'a-tara-017',
    personId: kMeId,
    tourId: 'sinhagad-climb',
    start: DateTime(2026, 4, 3, 6, 0),
    caption:
        'Good Friday, empty roads, and the ghat to ourselves until the first '
        'jeeps.',
    companionIds: const <String>['kabir'],
    effort: 0.98,
    kudos: 13,
  ),
  Activity(
    id: 'a-tara-018',
    personId: kMeId,
    tourId: 'sinhagad-trail',
    start: DateTime(2026, 4, 12, 5, 50),
    caption:
        'Out before the heat. We had the fort to ourselves until the first '
        'buses rolled in.',
    companionIds: const <String>['meenal'],
    effort: 0.92,
    kudos: 10,
  ),
  // May: Garhwal with Arjun.
  Activity(
    id: 'a-tara-019',
    personId: kMeId,
    tourId: 'khadakwasla-spin',
    start: DateTime(2026, 5, 3, 5, 50),
    caption: 'Summer rules: home before the sun gets serious.',
    companionIds: const <String>['kabir'],
    effort: 0.94,
    kudos: 8,
  ),
  Activity(
    id: 'a-tara-020',
    personId: kMeId,
    tourId: 'nag-tibba',
    start: DateTime(2026, 5, 10, 6, 40),
    title: 'Nag Tibba with Arjun',
    caption:
        'Arjun’s home hills. Oak forest, a shepherd’s dog that adopted us, '
        'and Bandarpunch sitting on the horizon all day.',
    companionIds: const <String>['arjun'],
    effort: 1.1,
    kudos: 23,
  ),
  Activity(
    id: 'a-tara-021',
    personId: kMeId,
    tourId: 'tungnath-chandrashila',
    start: DateTime(2026, 5, 13, 4, 15),
    title: 'Sunrise at Chandrashila',
    caption:
        'Head torches past Tungnath in the dark, then the last scramble to '
        'Chandrashila just as the sun hit Chaukhamba. Coldest chai of my '
        'life.',
    companionIds: const <String>['arjun'],
    effort: 1.05,
    kudos: 41,
  ),
  Activity(
    id: 'a-tara-022',
    personId: kMeId,
    tourId: 'vetal-tekdi-run',
    start: DateTime(2026, 5, 31, 6, 45),
    caption:
        'First proper clouds over the tekdi. The monsoon is close, you can '
        'smell it.',
    companionIds: const <String>['gauri'],
    effort: 0.93,
    kudos: 7,
  ),
  // June: the rains arrive.
  Activity(
    id: 'a-tara-023',
    personId: kMeId,
    tourId: 'sinhagad-climb',
    start: DateTime(2026, 6, 6, 6, 40),
    caption:
        'Last dry climb of the season, probably. The hills are already '
        'turning green at the edges.',
    companionIds: const <String>['kabir'],
    effort: 0.96,
    kudos: 12,
  ),
  Activity(
    id: 'a-tara-024',
    personId: kMeId,
    tourId: 'sinhagad-trail',
    start: DateTime(2026, 6, 14, 7, 0),
    title: 'First rain',
    caption:
        'The first real rain caught us below the Pune Darwaza. Nobody ran for '
        'cover.',
    companionIds: const <String>['meenal', 'gauri'],
    effort: 1.02,
    kudos: 18,
  ),
  Activity(
    id: 'a-tara-025',
    personId: kMeId,
    tourId: 'taljai-run',
    start: DateTime(2026, 6, 18, 6, 0),
    caption: 'Wet run before work. Snails all over the path.',
    effort: 0.94,
    kudos: 5,
  ),
  Activity(
    id: 'a-tara-026',
    personId: kMeId,
    tourId: 'andharban',
    start: DateTime(2026, 6, 20, 7, 0),
    caption:
        'Down through the dark forest with the Konkan opening up below. Every '
        'stream was already running.',
    companionIds: const <String>['meenal', 'rohan'],
    effort: 1.05,
    kudos: 20,
  ),
  Activity(
    id: 'a-tara-027',
    personId: kMeId,
    tourId: 'tamhini-ride',
    start: DateTime(2026, 6, 28, 6, 50),
    caption:
        'A waterfall on every bend of Tamhini and a puncture on the worst one. '
        'Kabir fixed it while I held the umbrella.',
    companionIds: const <String>['kabir'],
    effort: 0.97,
    kudos: 15,
  ),
  // July: the heart of the monsoon.
  Activity(
    id: 'a-tara-028',
    personId: kMeId,
    tourId: 'kalsubai',
    start: DateTime(2026, 7, 4, 6, 30),
    title: 'Kalsubai in the clouds',
    caption:
        'Ladders streaming with water, wind trying to take my poncho, and a '
        'summit that was all cloud. Hot bhajji at Bari made up for it.',
    companionIds: const <String>['meenal', 'rohan'],
    effort: 1.1,
    kudos: 32,
  ),
  Activity(
    id: 'a-tara-029',
    personId: kMeId,
    tourId: 'vetal-tekdi-run',
    start: DateTime(2026, 7, 8, 6, 0),
    companionIds: const <String>['gauri'],
    effort: 0.92,
    kudos: 6,
  ),
  Activity(
    id: 'a-tara-030',
    personId: kMeId,
    tourId: 'rajgad',
    start: DateTime(2026, 7, 12, 6, 45),
    title: 'Rajgad in the rain',
    caption:
        'Up the Chor Darwaza with a chain to hold and cloud pouring over '
        'Padmavati. Meenal says this is the only way to see Rajgad.',
    companionIds: const <String>['meenal'],
    effort: 1.06,
    kudos: 25,
  ),
  Activity(
    id: 'a-tara-031',
    personId: kMeId,
    tourId: 'panshet-trail-ride',
    start: DateTime(2026, 7, 18, 7, 15),
    title: 'Rained off at Panshet',
    caption:
        'Cut short in a downpour. The trail turned to red soup past the stream '
        'crossing, so we took the dam road home, soaked through.',
    companionIds: const <String>['kabir'],
    effort: 1.15,
    fraction: 0.6,
    kudos: 19,
  ),
  Activity(
    id: 'a-tara-032',
    personId: kMeId,
    tourId: 'sinhagad-trail',
    start: DateTime(2026, 7, 19, 7, 0),
    caption: 'Leeches. That is the whole review.',
    companionIds: const <String>['gauri', 'meenal'],
    effort: 1.04,
    kudos: 13,
  ),
  Activity(
    id: 'a-tara-033',
    personId: kMeId,
    tourId: 'harishchandragad',
    start: DateTime(2026, 7, 25, 6, 45),
    title: 'Konkan Kada',
    caption:
        'Stood at the edge of Konkan Kada with nothing below but moving cloud. '
        'Then it parted for a moment and the whole drop opened up.',
    companionIds: const <String>['meenal', 'rohan'],
    effort: 1.08,
    kudos: 30,
  ),
  Activity(
    id: 'a-tara-034',
    personId: kMeId,
    tourId: 'khadakwasla-spin',
    start: DateTime(2026, 7, 26, 16, 45),
    caption:
        'Lazy Sunday, evening spin. The lake is brimming and the dam gates '
        'are open.',
    companionIds: const <String>['kabir'],
    effort: 0.95,
    kudos: 9,
  ),
  Activity(
    id: 'a-tara-035',
    personId: kMeId,
    tourId: 'taljai-run',
    start: DateTime(2026, 7, 30, 6, 5),
    effort: 0.92,
    kudos: 4,
  ),
  // August: more rain, and Ladakh over Independence Day.
  Activity(
    id: 'a-tara-036',
    personId: kMeId,
    tourId: 'lohagad',
    start: DateTime(2026, 8, 2, 6, 50),
    caption:
        'Bhaje caves on the way up, Vinchu Kata lost in mist at the top. Gauri '
        'slipped once and laughed for the rest of the day.',
    companionIds: const <String>['meenal', 'gauri'],
    effort: 1.0,
    kudos: 17,
  ),
  Activity(
    id: 'a-tara-037',
    personId: kMeId,
    tourId: 'rajmachi-trail-ride',
    start: DateTime(2026, 8, 8, 7, 0),
    caption:
        'The Rajmachi track is more river than road in August. Pushed more '
        'than we rode and enjoyed every metre.',
    companionIds: const <String>['kabir', 'rohan'],
    effort: 1.12,
    kudos: 21,
  ),
  Activity(
    id: 'a-tara-038',
    personId: kMeId,
    tourId: 'leh-heritage-walk',
    start: DateTime(2026, 8, 13, 16, 0),
    caption:
        'A slow walk up to Shanti Stupa and the palace to get our lungs used '
        'to Leh. Tenzin insisted on butter tea at every stop.',
    companionIds: const <String>['tenzin', 'kabir'],
    effort: 1.15,
    kudos: 18,
  ),
  Activity(
    id: 'a-tara-039',
    personId: kMeId,
    tourId: 'khardung-la',
    start: DateTime(2026, 8, 15, 5, 0),
    title: 'Khardung La',
    caption:
        'Independence Day at the top of the road. Thin air, prayer flags and '
        'the slowest pedalling of my life, with Tenzin waiting at every bend.',
    companionIds: const <String>['tenzin', 'kabir'],
    effort: 1.2,
    kudos: 45,
  ),
  Activity(
    id: 'a-tara-040',
    personId: kMeId,
    tourId: 'vetal-tekdi-run',
    start: DateTime(2026, 8, 19, 6, 0),
    caption:
        'Back at sea level, or close enough. The tekdi has never felt so '
        'easy.',
    effort: 0.9,
    kudos: 8,
  ),
  Activity(
    id: 'a-tara-041',
    personId: kMeId,
    tourId: 'torna',
    start: DateTime(2026, 8, 30, 6, 45),
    caption:
        'Torna’s ridge in and out of the clouds. Rohan spotted a pit viper '
        'and talked about it all the way down.',
    companionIds: const <String>['meenal', 'rohan'],
    effort: 1.07,
    kudos: 22,
  ),
  // September: the tail of the monsoon, and Ganeshotsav in the city.
  Activity(
    id: 'a-tara-042',
    personId: kMeId,
    tourId: 'lavasa-ride',
    start: DateTime(2026, 9, 6, 6, 0),
    caption:
        'Temghar in the rain is something else. Cloud on the climb, '
        'waterfalls on the descent and a tea stall that never seems to '
        'close.',
    companionIds: const <String>['kabir'],
    effort: 1.03,
    kudos: 23,
  ),
  Activity(
    id: 'a-tara-043',
    personId: kMeId,
    tourId: 'andharban',
    start: DateTime(2026, 9, 12, 7, 0),
    caption:
        'Andharban at its greenest. We lost count of the waterfalls before '
        'lunch.',
    companionIds: const <String>['meenal', 'gauri'],
    effort: 1.02,
    kudos: 19,
  ),
  Activity(
    id: 'a-tara-044',
    personId: kMeId,
    tourId: 'khadakwasla-spin',
    start: DateTime(2026, 9, 17, 6, 10),
    caption:
        'Pandal music still going from last night. Quiet spin to clear my '
        'head.',
    effort: 0.92,
    kudos: 5,
  ),
  Activity(
    id: 'a-tara-045',
    personId: kMeId,
    tourId: 'tamhini-ride',
    start: DateTime(2026, 9, 20, 6, 50),
    caption: 'Tamhini again. Still green, still wet, still worth it.',
    companionIds: const <String>['kabir'],
    effort: 0.95,
    kudos: 14,
  ),
  Activity(
    id: 'a-tara-046',
    personId: kMeId,
    tourId: 'sinhagad-trail',
    start: DateTime(2026, 9, 26, 7, 0),
    caption:
        'Last monsoon weekend on Sinhagad. Kanda bhaji at the top, as '
        'tradition demands.',
    companionIds: const <String>['meenal'],
    effort: 0.95,
    kudos: 11,
  ),
  Activity(
    id: 'a-tara-047',
    personId: kMeId,
    tourId: 'sinhagad-climb',
    start: DateTime(2026, 9, 27, 6, 35),
    caption: 'Best climb of the year. The legs finally showed up.',
    companionIds: const <String>['kabir'],
    effort: 0.93,
    kudos: 13,
  ),
  // October: the Dhauladhar over the Gandhi Jayanti weekend.
  Activity(
    id: 'a-tara-048',
    personId: kMeId,
    tourId: 'triund',
    start: DateTime(2026, 10, 2, 7, 0),
    title: 'Triund after the rains',
    caption:
        'Clear sky after the monsoon and the Dhauladhar wall close enough to '
        'touch. Dev knew every chai shack by name.',
    companionIds: const <String>['dev'],
    effort: 1.0,
    kudos: 28,
  ),
  Activity(
    id: 'a-tara-049',
    personId: kMeId,
    tourId: 'bir-billing-climb',
    start: DateTime(2026, 10, 4, 7, 30),
    caption:
        'Bir to Billing with paragliders turning overhead the whole way. The '
        'descent was over far too soon.',
    companionIds: const <String>['dev'],
    effort: 1.08,
    kudos: 24,
  ),
  Activity(
    id: 'a-tara-050',
    personId: kMeId,
    tourId: 'rajmachi-trail-ride',
    start: DateTime(2026, 10, 18, 7, 0),
    caption:
        'Rajmachi in October: dry, fast and dusty. The village had chai ready '
        'before we asked.',
    companionIds: const <String>['kabir'],
    effort: 0.98,
    kudos: 15,
  ),
  Activity(
    id: 'a-tara-051',
    personId: kMeId,
    tourId: 'taljai-run',
    start: DateTime(2026, 10, 22, 17, 15),
    caption:
        'Evening loop after work. Bats out over the trees before we finished.',
    companionIds: const <String>['gauri'],
    effort: 0.9,
    kudos: 7,
  ),
  // November: the Western Ghats in the week after Diwali.
  Activity(
    id: 'a-tara-052',
    personId: kMeId,
    tourId: 'sinhagad-climb',
    start: DateTime(2026, 11, 1, 6, 15),
    companionIds: const <String>['kabir'],
    effort: 0.94,
    kudos: 12,
  ),
  Activity(
    id: 'a-tara-053',
    personId: kMeId,
    tourId: 'kudremukh',
    start: DateTime(2026, 11, 12, 6, 45),
    title: 'Kudremukh',
    caption:
        'Grassland and shola all the way up, and the horse-face ridge clear at '
        'the top. Ananya pulled leeches off both of us at the stream.',
    companionIds: const <String>['ananya'],
    effort: 1.05,
    kudos: 27,
  ),
  Activity(
    id: 'a-tara-054',
    personId: kMeId,
    tourId: 'coonoor-kotagiri',
    start: DateTime(2026, 11, 15, 7, 0),
    title: 'Tea road with Lakshmi',
    caption:
        'Rolling road through the tea gardens with Lakshmi, who waved at '
        'every estate gate. Best cup of tea of the year at Kotagiri.',
    companionIds: const <String>['lakshmi'],
    effort: 1.0,
    kudos: 20,
  ),
  Activity(
    id: 'a-tara-055',
    personId: kMeId,
    tourId: 'panshet-trail-ride',
    start: DateTime(2026, 11, 29, 7, 0),
    caption:
        'Back at Panshet to finish what the July rain stopped. Dry trail, '
        'clear water, no excuses.',
    companionIds: const <String>['kabir'],
    effort: 0.96,
    kudos: 14,
  ),
  // December, so far.
  Activity(
    id: 'a-tara-056',
    personId: kMeId,
    tourId: 'sinhagad-trail',
    start: DateTime(2026, 12, 6, 6, 50),
    caption:
        'Winter haze over Khadakwasla and the first cold morning of the '
        'season. Gauri swears the last stretch gets steeper every year.',
    companionIds: const <String>['meenal', 'gauri'],
    effort: 0.94,
    kudos: 16,
  ),
  Activity(
    id: 'a-tara-057',
    personId: kMeId,
    tourId: 'vetal-tekdi-run',
    start: DateTime(2026, 12, 7, 6, 0),
    caption:
        'Fastest loop of the year, I think. Nobody was watching, so it '
        'counts.',
    effort: 0.88,
    kudos: 6,
  ),
  Activity(
    id: 'a-tara-058',
    personId: kMeId,
    tourId: 'khadakwasla-spin',
    start: DateTime(2026, 12, 9, 6, 10),
    caption:
        'Mist on the lake and cold fingers. Kabir has started bringing a '
        'flask, which changes everything.',
    companionIds: const <String>['kabir'],
    effort: 0.92,
    kudos: 11,
  ),
];

/// Outings of the people Tara follows, oldest first within each person:
/// mostly from the last five weeks, plus an older one or two so that their
/// profiles have some history.
final List<Activity> _friends = <Activity>[
  // Kabir, Pune.
  Activity(
    id: 'a-kabir-001',
    personId: 'kabir',
    tourId: 'sinhagad-climb',
    start: DateTime(2026, 4, 18, 5, 50),
    caption: 'Heat wave or not, Saturday is Sinhagad day.',
    effort: 0.9,
    kudos: 14,
  ),
  Activity(
    id: 'a-kabir-002',
    personId: 'kabir',
    tourId: 'tamhini-ride',
    start: DateTime(2026, 11, 8, 6, 15),
    caption:
        'Diwali morning and the roads were empty. Cracker smoke over Pune, '
        'clean air in the ghat.',
    effort: 0.9,
    kudos: 17,
  ),
  Activity(
    id: 'a-kabir-003',
    personId: 'kabir',
    tourId: 'rajmachi-trail-ride',
    start: DateTime(2026, 11, 21, 6, 40),
    caption:
        'Rode with Omkar from Satara, who descends as if the trail owes him '
        'money.',
    companionIds: const <String>['omkar'],
    effort: 0.92,
    kudos: 22,
  ),
  Activity(
    id: 'a-kabir-004',
    personId: 'kabir',
    tourId: 'lavasa-ride',
    start: DateTime(2026, 12, 6, 6, 30),
    title: 'Lavasa with Rohan',
    caption:
        'Rohan insisted the climb back was shorter than the climb out. It was '
        'not.',
    companionIds: const <String>['rohan'],
    effort: 0.97,
    kudos: 31,
  ),
  Activity(
    id: 'a-kabir-005',
    personId: 'kabir',
    tourId: 'sinhagad-climb',
    start: DateTime(2026, 12, 12, 5, 45),
    caption: 'Sinhagad before the city woke up. Cold descent, warm misal after.',
    effort: 0.94,
    kudos: 9,
  ),
  // Meenal, Pune.
  Activity(
    id: 'a-meenal-001',
    personId: 'meenal',
    tourId: 'katraj-sinhagad',
    start: DateTime(2026, 11, 14, 7, 0),
    caption:
        'Katraj to Sinhagad in daylight for once. Golden grass on every hill '
        'and not a drop of rain.',
    companionIds: const <String>['rohan'],
    effort: 1.0,
    kudos: 19,
  ),
  Activity(
    id: 'a-meenal-002',
    personId: 'meenal',
    tourId: 'rajgad',
    start: DateTime(2026, 11, 22, 6, 45),
    caption:
        'Rajgad without the clouds. Gauri finally saw what the fuss is about.',
    companionIds: const <String>['gauri'],
    effort: 1.02,
    kudos: 21,
  ),
  Activity(
    id: 'a-meenal-003',
    personId: 'meenal',
    tourId: 'torna',
    start: DateTime(2026, 11, 28, 6, 30),
    caption:
        'Torna in late November, the grass gone gold and the valleys hazy '
        'below.',
    companionIds: const <String>['rohan'],
    effort: 1.0,
    kudos: 18,
  ),
  Activity(
    id: 'a-meenal-004',
    personId: 'meenal',
    tourId: 'taljai-run',
    start: DateTime(2026, 12, 1, 6, 10),
    caption: 'December, and finally a jacket morning.',
    effort: 0.93,
    kudos: 6,
  ),
  Activity(
    id: 'a-meenal-005',
    personId: 'meenal',
    tourId: 'vetal-tekdi-run',
    start: DateTime(2026, 12, 11, 6, 20),
    caption:
        'Tekdi with Gauri. We talked the whole way, so it does not count as '
        'training.',
    companionIds: const <String>['gauri'],
    effort: 0.91,
    kudos: 10,
  ),
  // Rohan, Mumbai.
  Activity(
    id: 'a-rohan-001',
    personId: 'rohan',
    tourId: 'andharban',
    start: DateTime(2026, 11, 7, 6, 30),
    caption:
        'Andharban after the monsoon. Still green, fewer crowds and '
        'butterflies everywhere.',
    effort: 1.0,
    kudos: 15,
  ),
  Activity(
    id: 'a-rohan-002',
    personId: 'rohan',
    tourId: 'lohagad',
    start: DateTime(2026, 11, 22, 7, 0),
    caption:
        'Quick Lohagad from Malavli with my cousins. Their first fort, so I '
        'was on my best behaviour.',
    effort: 0.95,
    kudos: 12,
  ),
  Activity(
    id: 'a-rohan-003',
    personId: 'rohan',
    tourId: 'tamhini-ride',
    start: DateTime(2026, 11, 29, 6, 15),
    caption: 'Mulshi to Tamhini on a cold, clear morning. The lake was steaming.',
    effort: 0.98,
    kudos: 14,
  ),
  Activity(
    id: 'a-rohan-004',
    personId: 'rohan',
    tourId: 'harishchandragad',
    start: DateTime(2026, 12, 5, 6, 0),
    title: 'Konkan Kada, clear',
    caption:
        'Konkan Kada on a clear winter morning. You can see why people sit '
        'there for hours.',
    effort: 1.04,
    kudos: 24,
  ),
  // Gauri, Pune.
  Activity(
    id: 'a-gauri-001',
    personId: 'gauri',
    tourId: 'taljai-run',
    start: DateTime(2026, 11, 19, 17, 20),
    caption: 'After-work loop, done just before dark.',
    effort: 0.95,
    kudos: 7,
  ),
  Activity(
    id: 'a-gauri-002',
    personId: 'gauri',
    tourId: 'lohagad',
    start: DateTime(2026, 11, 29, 6, 30),
    caption:
        'Lohagad with Meenal. Bhaje caves in winter light, which nobody talks '
        'about enough.',
    companionIds: const <String>['meenal'],
    effort: 0.98,
    kudos: 13,
  ),
  Activity(
    id: 'a-gauri-003',
    personId: 'gauri',
    tourId: 'vetal-tekdi-run',
    start: DateTime(2026, 12, 8, 6, 0),
    caption: 'New shoes, same hill.',
    effort: 0.9,
    kudos: 8,
  ),
  Activity(
    id: 'a-gauri-004',
    personId: 'gauri',
    tourId: 'taljai-run',
    start: DateTime(2026, 12, 12, 6, 15),
    caption: 'Saturday loop with Meenal. Cold enough to see our breath.',
    companionIds: const <String>['meenal'],
    effort: 0.89,
    kudos: 5,
  ),
  // Ananya, Bengaluru.
  Activity(
    id: 'a-ananya-001',
    personId: 'ananya',
    tourId: 'chembra',
    start: DateTime(2026, 10, 25, 6, 30),
    caption: 'Chembra after the rains, the heart lake full to the brim.',
    effort: 1.0,
    kudos: 14,
  ),
  Activity(
    id: 'a-ananya-002',
    personId: 'ananya',
    tourId: 'vetal-tekdi-run',
    start: DateTime(2026, 11, 18, 6, 15),
    caption:
        'Work trip to Pune, so I borrowed Tara’s tekdi before the meetings. '
        'Peacocks included.',
    effort: 0.92,
    kudos: 11,
  ),
  Activity(
    id: 'a-ananya-003',
    personId: 'ananya',
    tourId: 'kumara-parvatha',
    start: DateTime(2026, 12, 5, 5, 30),
    title: 'Kumara Parvatha in a day',
    caption:
        'Up from Kukke in the dark and back down by evening. Nisha and I are '
        'not speaking to our knees.',
    companionIds: const <String>['nisha'],
    effort: 0.96,
    kudos: 29,
  ),
  // Arjun, Dehradun.
  Activity(
    id: 'a-arjun-001',
    personId: 'arjun',
    tourId: 'valley-of-flowers',
    start: DateTime(2026, 8, 8, 6, 30),
    caption: 'Peak bloom in the valley. Blue poppies, if you know where to look.',
    effort: 1.0,
    kudos: 26,
  ),
  Activity(
    id: 'a-arjun-002',
    personId: 'arjun',
    tourId: 'nag-tibba',
    start: DateTime(2026, 11, 15, 7, 0),
    caption:
        'Took my cousins up Nag Tibba. Fresh snow on the big peaks across the '
        'valley.',
    effort: 0.95,
    kudos: 15,
  ),
  Activity(
    id: 'a-arjun-003',
    personId: 'arjun',
    tourId: 'kedarkantha',
    start: DateTime(2026, 12, 3, 8, 0),
    title: 'Kedarkantha, first snow',
    caption:
        'Led a group up through pine and oak into the first proper snow of '
        'the season. Summit morning was blue and silent.',
    effort: 1.1,
    kudos: 34,
  ),
  // Dev, Dharamshala.
  Activity(
    id: 'a-dev-001',
    personId: 'dev',
    tourId: 'triund',
    start: DateTime(2026, 8, 9, 6, 0),
    caption:
        'Triund in the monsoon: cloud, leeches and one sudden window of blue.',
    effort: 1.05,
    kudos: 16,
  ),
  Activity(
    id: 'a-dev-002',
    personId: 'dev',
    tourId: 'bir-billing-climb',
    start: DateTime(2026, 11, 29, 7, 30),
    caption:
        'Bir to Billing on a still morning, gliders waiting at the top for '
        'the wind.',
    effort: 0.95,
    kudos: 13,
  ),
  Activity(
    id: 'a-dev-003',
    personId: 'dev',
    tourId: 'triund',
    start: DateTime(2026, 12, 11, 8, 0),
    caption:
        'Snow on the Dhauladhar wall and nobody on the ridge. Winter is the '
        'best kept secret up here.',
    effort: 0.98,
    kudos: 19,
  ),
  // Tenzin, Leh.
  Activity(
    id: 'a-tenzin-001',
    personId: 'tenzin',
    tourId: 'khardung-la',
    start: DateTime(2026, 6, 21, 6, 0),
    caption:
        'Season opener to the top of the pass. Snow walls still taller than '
        'the trucks.',
    effort: 1.0,
    kudos: 25,
  ),
  Activity(
    id: 'a-tenzin-002',
    personId: 'tenzin',
    tourId: 'leh-heritage-walk',
    start: DateTime(2026, 11, 21, 11, 0),
    caption: 'The tourists have gone home. Leh is ours again.',
    effort: 1.0,
    kudos: 9,
  ),
  Activity(
    id: 'a-tenzin-003',
    personId: 'tenzin',
    tourId: 'leh-heritage-walk',
    start: DateTime(2026, 12, 10, 13, 0),
    caption:
        'Frozen puddles all the way to Shanti Stupa. Had the palace almost to '
        'myself.',
    effort: 1.05,
    kudos: 12,
  ),
  // Zoya, Bhopal.
  Activity(
    id: 'a-zoya-001',
    personId: 'zoya',
    tourId: 'chauragarh',
    start: DateTime(2026, 9, 26, 6, 0),
    caption:
        'After the rains the steps are green with moss. Slow going, but the '
        'valley was full of cloud.',
    effort: 1.0,
    kudos: 14,
  ),
  Activity(
    id: 'a-zoya-002',
    personId: 'zoya',
    tourId: 'pachmarhi-loop',
    start: DateTime(2026, 11, 21, 7, 0),
    caption:
        'Viewpoint loop with Farhan. Langurs on the road at Priyadarshini, as '
        'always.',
    companionIds: const <String>['farhan'],
    effort: 0.95,
    kudos: 12,
  ),
  Activity(
    id: 'a-zoya-003',
    personId: 'zoya',
    tourId: 'dhoopgarh',
    start: DateTime(2026, 12, 6, 15, 30),
    caption: 'Winter sunset from Dhoopgarh, the valley filling with blue haze.',
    effort: 0.97,
    kudos: 17,
  ),
  // Farhan, Jabalpur.
  Activity(
    id: 'a-farhan-001',
    personId: 'farhan',
    tourId: 'bhedaghat',
    start: DateTime(2026, 9, 6, 7, 0),
    caption:
        'Dhuandhar at full roar after the rains. Spray on the path well before '
        'the falls.',
    effort: 1.0,
    kudos: 11,
  ),
  Activity(
    id: 'a-farhan-002',
    personId: 'farhan',
    tourId: 'pachmarhi-loop',
    start: DateTime(2026, 11, 22, 6, 45),
    caption:
        'Did the loop again the morning after, alone this time and at my own '
        'pace.',
    effort: 0.94,
    kudos: 9,
  ),
  Activity(
    id: 'a-farhan-003',
    personId: 'farhan',
    tourId: 'bhedaghat',
    start: DateTime(2026, 12, 11, 7, 5),
    caption:
        'Morning walk along the gorge with my father. He still knows the '
        'boatmen by name.',
    effort: 1.0,
    kudos: 8,
  ),
  // Joel, Margao.
  Activity(
    id: 'a-joel-001',
    personId: 'joel',
    tourId: 'divar-island',
    start: DateTime(2026, 7, 12, 7, 0),
    caption: 'Monsoon on Divar. The paddy is a green nobody can photograph.',
    effort: 1.0,
    kudos: 13,
  ),
  Activity(
    id: 'a-joel-002',
    personId: 'joel',
    tourId: 'cabo-de-rama-ride',
    start: DateTime(2026, 11, 29, 6, 30),
    caption:
        'Cabo de Rama in winter: blue water, red laterite and the chapel bell '
        'ringing as I rolled in.',
    effort: 0.95,
    kudos: 15,
  ),
  Activity(
    id: 'a-joel-003',
    personId: 'joel',
    tourId: 'divar-island',
    start: DateTime(2026, 12, 12, 6, 30),
    caption:
        'First ferry across with mist on the Mandovi. Home before the bakery '
        'ran out of poi.',
    effort: 0.93,
    kudos: 7,
  ),
  // Nisha, Kochi.
  Activity(
    id: 'a-nisha-001',
    personId: 'nisha',
    tourId: 'kudremukh',
    start: DateTime(2026, 10, 18, 6, 30),
    caption:
        'Kudremukh open again after the monsoon. The grass was taller than me '
        'in places.',
    effort: 1.02,
    kudos: 16,
  ),
  Activity(
    id: 'a-nisha-002',
    personId: 'nisha',
    tourId: 'chembra',
    start: DateTime(2026, 11, 29, 6, 30),
    caption: 'Chembra at sunrise. The heart lake held the whole sky.',
    effort: 0.97,
    kudos: 13,
  ),
  // Lakshmi, Coonoor.
  Activity(
    id: 'a-lakshmi-001',
    personId: 'lakshmi',
    tourId: 'coonoor-kotagiri',
    start: DateTime(2026, 8, 23, 7, 0),
    caption:
        'Monsoon mist on the tea road. Could not see the hills, could smell '
        'the tea.',
    effort: 1.0,
    kudos: 12,
  ),
  Activity(
    id: 'a-lakshmi-002',
    personId: 'lakshmi',
    tourId: 'chembra',
    start: DateTime(2026, 11, 22, 7, 30),
    caption: 'Drove over to Wayanad for Chembra. Worth every hairpin.',
    effort: 0.98,
    kudos: 10,
  ),
  Activity(
    id: 'a-lakshmi-003',
    personId: 'lakshmi',
    tourId: 'coonoor-kotagiri',
    start: DateTime(2026, 12, 11, 6, 55),
    caption: 'Frost on the tea at Kotagiri. Gloves were not enough.',
    effort: 0.96,
    kudos: 14,
  ),
];

/// A few outings by people Tara does not follow yet, for their profiles.
final List<Activity> _strangers = <Activity>[
  Activity(
    id: 'a-vikram-001',
    personId: 'vikram',
    tourId: 'khardung-la',
    start: DateTime(2026, 9, 8, 5, 30),
    caption:
        'Rode up from Leh with the club. The Aravalli did not prepare me for '
        'this.',
    effort: 1.05,
    kudos: 21,
  ),
  Activity(
    id: 'a-vikram-002',
    personId: 'vikram',
    tourId: 'lavasa-ride',
    start: DateTime(2026, 11, 28, 6, 30),
    caption:
        'In Pune for a wedding and sneaked in Temghar. Your ghats are greener '
        'than ours.',
    effort: 0.95,
    kudos: 12,
  ),
  Activity(
    id: 'a-sana-001',
    personId: 'sana',
    tourId: 'harishchandragad',
    start: DateTime(2026, 11, 22, 6, 30),
    caption:
        'Harishchandragad from Pachnai. Taramati for sunrise, Konkan Kada for '
        'breakfast.',
    effort: 1.02,
    kudos: 14,
  ),
  Activity(
    id: 'a-sana-002',
    personId: 'sana',
    tourId: 'kalsubai',
    start: DateTime(2026, 12, 6, 6, 0),
    caption:
        'Kalsubai again, and for once a clear summit. Bhandardara lake shining '
        'far below.',
    effort: 1.0,
    kudos: 18,
  ),
  Activity(
    id: 'a-omkar-001',
    personId: 'omkar',
    tourId: 'panshet-trail-ride',
    start: DateTime(2026, 11, 14, 6, 30),
    caption:
        'Panshet singletrack with the backwaters beside me all morning. Dry, '
        'fast, perfect.',
    effort: 0.9,
    kudos: 11,
  ),
  Activity(
    id: 'a-omkar-002',
    personId: 'omkar',
    tourId: 'rajgad',
    start: DateTime(2026, 12, 6, 7, 0),
    caption:
        'Rajgad from Gunjavane. Balekilla in the clouds for a minute, then '
        'gone.',
    effort: 0.98,
    kudos: 13,
  ),
  Activity(
    id: 'a-pema-001',
    personId: 'pema',
    tourId: 'valley-of-flowers',
    start: DateTime(2026, 8, 15, 7, 0),
    caption:
        'Came all the way from Gangtok for this. The valley did not '
        'disappoint.',
    effort: 1.05,
    kudos: 22,
  ),
  Activity(
    id: 'a-pema-002',
    personId: 'pema',
    tourId: 'triund',
    start: DateTime(2026, 12, 5, 7, 30),
    caption: 'Triund in winter. Reminded me of home, with more chai stalls.',
    effort: 1.0,
    kudos: 15,
  ),
];
