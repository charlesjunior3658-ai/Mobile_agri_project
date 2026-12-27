// The only line that changes when the real back-end is ready.

import 'farm_repository.dart';
import 'fake_farm_repository.dart';

final FarmRepository repository = FakeFarmRepository();
// later: final FarmRepository repository = SupabaseFarmRepository();
