// Temporary probe, deleted before hand-over.
import 'package:flutter_test/flutter_test.dart';
import 'package:pagdandi/core/geo/specs.dart';
import 'package:pagdandi/core/geo/terrain.dart';

void main() {
  test('probe jumps', () {
    void scan(int seed, double r, double x, double y, bool forms) {
      final Terrain t = Terrain(TerrainSpec(seed: seed, roughness: r, landforms: forms ? const <Landform>[Landform(0.4, 0.6, height: 0.5), Landform(0.9, 0.2, radius: 0.3, height: -0.6)] : const <Landform>[]));
      final StringBuffer sb = StringBuffer();
      double prev = t.heightAt(x, y);
      for (int k = 1; k <= 20; k++) {
        final double h = t.heightAt(x + k * 0.35e-7, y + k * 0.35e-7);
        sb.write('${((h - prev) * 1e6).toStringAsFixed(2)} ');
        prev = h;
      }
      // ignore: avoid_print
      print('seed $seed r $r: steps(1e-6 units) $sb');
    }

    scan(209, 0.0, 1.2258273124694825, 0.912739658355713, false);
    scan(131, 0.3, 0.7576453208923339, 0.7487012863159179, false);
    scan(79, 0.6, -0.20838479995727538, 0.3669047355651856, false);
    scan(14, 1.0, 1.261452865600586, 0.05529394149780276, true);
  });
}
