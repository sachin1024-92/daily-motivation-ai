import 'package:flutter/widgets.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'core/app_state.dart';

void main() {
  bootstrap();
  runApp(PagdandiApp(state: AppState()));
}
