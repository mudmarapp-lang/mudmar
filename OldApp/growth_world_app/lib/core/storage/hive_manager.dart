import 'package:hive_flutter/hive_flutter.dart';

class HiveManager {
  static Future<void> init() async {
    await Hive.initFlutter();
    
    // TODO: Register Hive adapters here
    // Hive.registerAdapter(TicketSnapshotModelAdapter());
    
    // TODO: Open Hive boxes for offline-first capabilities
    // await Hive.openBox('subscriptions_box');
  }
}
