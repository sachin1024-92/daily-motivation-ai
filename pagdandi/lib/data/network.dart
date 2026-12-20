import 'dart:ui' show Offset;

import 'package:pagdandi/core/geo/network.dart';
import 'package:pagdandi/core/models.dart';

/// The trail network the route planner works on: the country south-west of
/// Pune between Khadakwasla lake and Sinhagad, drawn as a schematic.
const TrailNetworkSpec kPlannerNetwork = TrailNetworkSpec(
  name: 'Khadakwasla and Sinhagad',
  terrain: TerrainSpec(
    seed: 1337,
    roughness: 0.45,
    forest: 0.45,
    waterLevel: 0.04,
    landforms: <Landform>[
      // Khadakwasla lake, the drowned Mutha valley, with the dam at its east
      // end.
      Landform(0.69, 0.22, radius: 0.03, height: -0.6),
      Landform(0.627, 0.234, radius: 0.029, height: -0.59),
      Landform(0.563, 0.238, radius: 0.028, height: -0.57),
      Landform(0.499, 0.242, radius: 0.028, height: -0.56),
      Landform(0.437, 0.26, radius: 0.027, height: -0.54),
      Landform(0.373, 0.268, radius: 0.026, height: -0.53),
      Landform(0.31, 0.285, radius: 0.026, height: -0.51),
      // Varasgaon lake in the west.
      Landform(0.13, 0.3, radius: 0.028, height: -0.5),
      Landform(0.067, 0.289, radius: 0.028, height: -0.5),
      Landform(0.003, 0.29, radius: 0.028, height: -0.5),
      Landform(-0.06, 0.3, radius: 0.028, height: -0.5),
      // Panshet lake, south of it over a ridge.
      Landform(0.14, 0.5, radius: 0.028, height: -0.55),
      Landform(0.093, 0.513, radius: 0.028, height: -0.55),
      Landform(0.045, 0.524, radius: 0.028, height: -0.55),
      Landform(-0.002, 0.512, radius: 0.028, height: -0.55),
      Landform(-0.05, 0.5, radius: 0.028, height: -0.55),
      // Rises and hollows under the places of the network, fitted so each
      // sits at about its real height.
      Landform(0.8, 0.1, radius: 0.06, height: -0.048),
      Landform(0.53, 0.18, radius: 0.04, height: -0.059),
      Landform(0.3, 0.33, radius: 0.04, height: -0.17),
      Landform(0.56, 0.36, radius: 0.05, height: -0.066),
      Landform(0.6, 0.48, radius: 0.04, height: -0.132),
      Landform(0.54, 0.84, radius: 0.05, height: -0.067),
      Landform(0.74, 0.8, radius: 0.05, height: 0.051),
      Landform(0.9, 0.44, radius: 0.04, height: -0.039),
      Landform(0.16, 0.3, radius: 0.04, height: -0.034),
      // Sinhagad, raised to be the highest ground on the map.
      Landform(0.52, 0.62, radius: 0.05, height: 0.122),
      // The ridge east to Katraj, with its saddle half way along.
      Landform(0.71, 0.54, radius: 0.035, height: 0.107),
      Landform(0.79, 0.5, radius: 0.035, height: 0.055),
      Landform(0.85, 0.465, radius: 0.03, height: -0.061),
      // Broad country held lower than the relief alone would put it: the
      // city in the north-east and the hills north and west of the lake.
      Landform(0.93, 0.28, radius: 0.1, height: -0.189),
      Landform(0.45, 0.05, radius: 0.1, height: -0.084),
      Landform(0.15, 0.1, radius: 0.1, height: -0.077),
      Landform(0.3, 0.6, radius: 0.08, height: 0.035),
    ],
  ),
  nodes: <TrailNode>[
    TrailNode(
      id: 'warje',
      name: 'Warje',
      pos: Offset(0.8, 0.1),
      blurb: 'The western edge of Pune, where the city gives way to the hills.',
    ),
    TrailNode(
      id: 'khadakwasla-dam',
      name: 'Khadakwasla dam',
      pos: Offset(0.762, 0.218),
      kind: HighlightKind.lake,
      blurb:
          'The old stone dam that holds back Pune’s water, with snack stalls '
          'along the road beside it.',
    ),
    TrailNode(
      id: 'kudje',
      name: 'Kudje',
      pos: Offset(0.53, 0.18),
      blurb: 'A village on the quiet north shore of the lake.',
    ),
    TrailNode(
      id: 'khanapur',
      name: 'Khanapur',
      pos: Offset(0.3, 0.33),
      blurb: 'A village near the head of the lake, on the road out to Panshet.',
    ),
    TrailNode(
      id: 'donje',
      name: 'Donje',
      pos: Offset(0.56, 0.36),
      blurb: 'The village at the foot of the Sinhagad ghat road.',
    ),
    TrailNode(
      id: 'atkarwadi',
      name: 'Atkarwadi',
      pos: Offset(0.6, 0.48),
      blurb:
          'A hamlet under Sinhagad where the old foot trail up to the fort '
          'begins.',
    ),
    TrailNode(
      id: 'sinhagad',
      name: 'Sinhagad Fort',
      pos: Offset(0.534, 0.607),
      kind: HighlightKind.fort,
      blurb:
          'The fort on the highest hill, with curd and bhaji stalls inside its '
          'walls.',
    ),
    TrailNode(
      id: 'kalyan',
      name: 'Kalyan',
      pos: Offset(0.54, 0.84),
      blurb:
          'The village below the Kalyan Darwaza, on the south side of the '
          'fort.',
    ),
    TrailNode(
      id: 'kondhanpur',
      name: 'Kondhanpur',
      pos: Offset(0.74, 0.8),
      blurb:
          'A village in the valley south-east of the fort, on the old road to '
          'Katraj.',
    ),
    TrailNode(
      id: 'ridge-saddle',
      name: 'Ridge saddle',
      pos: Offset(0.71, 0.54),
      kind: HighlightKind.pass,
      blurb:
          'A dip half way along the ridge from Katraj, where a track drops '
          'south to Kondhanpur.',
    ),
    TrailNode(
      id: 'katraj-tunnel',
      name: 'Old Katraj tunnel',
      pos: Offset(0.88, 0.44),
      kind: HighlightKind.pass,
      blurb:
          'The old road tunnel under the Katraj ghat, where the ridge walk to '
          'Sinhagad begins.',
    ),
    TrailNode(
      id: 'panshet-dam',
      name: 'Panshet dam',
      pos: Offset(0.17, 0.5),
      kind: HighlightKind.lake,
      blurb: 'The dam on the Ambi, at the east end of the Panshet lake.',
    ),
    TrailNode(
      id: 'varasgaon-dam',
      name: 'Varasgaon dam',
      pos: Offset(0.16, 0.3),
      kind: HighlightKind.lake,
      blurb: 'The dam on the Mose, over the ridge from Panshet.',
    ),
  ],
  edges: <TrailEdge>[
    // Roads, open to everyone: out of the city, round both shores of the lake
    // and on to Panshet, and the old ghat road from Katraj round the south.
    TrailEdge(
      a: 'warje',
      b: 'khadakwasla-dam',
      via: <Offset>[Offset(0.78, 0.16)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    TrailEdge(
      a: 'warje',
      b: 'katraj-tunnel',
      via: <Offset>[Offset(0.85, 0.2), Offset(0.89, 0.32)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    TrailEdge(
      a: 'khadakwasla-dam',
      b: 'kudje',
      via: <Offset>[Offset(0.72, 0.15), Offset(0.62, 0.14)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    TrailEdge(
      a: 'kudje',
      b: 'khanapur',
      via: <Offset>[Offset(0.44, 0.2), Offset(0.34, 0.22), Offset(0.27, 0.27)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    TrailEdge(
      a: 'khadakwasla-dam',
      b: 'donje',
      via: <Offset>[Offset(0.76, 0.29), Offset(0.66, 0.335)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    TrailEdge(
      a: 'donje',
      b: 'khanapur',
      via: <Offset>[Offset(0.46, 0.33), Offset(0.37, 0.33)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    TrailEdge(
      a: 'donje',
      b: 'atkarwadi',
      via: <Offset>[Offset(0.59, 0.42)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    TrailEdge(
      a: 'khanapur',
      b: 'panshet-dam',
      via: <Offset>[Offset(0.25, 0.42)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    TrailEdge(
      a: 'kalyan',
      b: 'kondhanpur',
      via: <Offset>[Offset(0.64, 0.84)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    TrailEdge(
      a: 'kondhanpur',
      b: 'katraj-tunnel',
      via: <Offset>[Offset(0.83, 0.72), Offset(0.87, 0.56)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    // The ghat road up Sinhagad, swinging out west so its bends stay rideable.
    TrailEdge(
      a: 'donje',
      b: 'sinhagad',
      via: <Offset>[Offset(0.5, 0.42), Offset(0.45, 0.5), Offset(0.49, 0.56)],
      surface: Surface.asphalt,
      wayType: WayType.road,
    ),
    // Paths of steps and rock on the fort and along the ridge, for feet only.
    TrailEdge(
      a: 'atkarwadi',
      b: 'sinhagad',
      via: <Offset>[Offset(0.57, 0.55)],
      surface: Surface.rocky,
      wayType: WayType.mountainPath,
      sports: <Sport>{Sport.hike, Sport.run},
    ),
    TrailEdge(
      a: 'sinhagad',
      b: 'kalyan',
      via: <Offset>[Offset(0.52, 0.72)],
      surface: Surface.trail,
      wayType: WayType.mountainPath,
      sports: <Sport>{Sport.hike, Sport.run},
    ),
    TrailEdge(
      a: 'katraj-tunnel',
      b: 'ridge-saddle',
      via: <Offset>[Offset(0.84, 0.47), Offset(0.79, 0.5)],
      surface: Surface.trail,
      wayType: WayType.mountainPath,
      sports: <Sport>{Sport.hike, Sport.run},
    ),
    TrailEdge(
      a: 'ridge-saddle',
      b: 'sinhagad',
      via: <Offset>[Offset(0.63, 0.58)],
      surface: Surface.trail,
      wayType: WayType.mountainPath,
      sports: <Sport>{Sport.hike, Sport.run},
    ),
    // Forest tracks: fine on a mountain bike, too rough for a road bike.
    TrailEdge(
      a: 'ridge-saddle',
      b: 'kondhanpur',
      via: <Offset>[Offset(0.73, 0.67)],
      surface: Surface.gravel,
      wayType: WayType.forestTrack,
      sports: <Sport>{Sport.hike, Sport.run, Sport.mtb},
    ),
    TrailEdge(
      a: 'panshet-dam',
      b: 'varasgaon-dam',
      via: <Offset>[Offset(0.2, 0.4)],
      surface: Surface.gravel,
      wayType: WayType.forestTrack,
      sports: <Sport>{Sport.hike, Sport.run, Sport.mtb},
    ),
    TrailEdge(
      a: 'kudje',
      b: 'varasgaon-dam',
      via: <Offset>[Offset(0.4, 0.13), Offset(0.24, 0.2)],
      surface: Surface.gravel,
      wayType: WayType.forestTrack,
      sports: <Sport>{Sport.hike, Sport.run, Sport.mtb},
    ),
    TrailEdge(
      a: 'panshet-dam',
      b: 'kalyan',
      via: <Offset>[Offset(0.28, 0.66), Offset(0.42, 0.8)],
      surface: Surface.gravel,
      wayType: WayType.forestTrack,
      sports: <Sport>{Sport.hike, Sport.run, Sport.mtb},
    ),
  ],
  kmPerUnit: 28,
  minAlt: 540,
  maxAlt: 1420,
);
