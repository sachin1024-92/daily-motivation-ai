import 'package:flutter/widgets.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'data/demo.dart';

void main() {
  bootstrap();
  runApp(PagdandiApp(state: Demo.seedState()));
}
