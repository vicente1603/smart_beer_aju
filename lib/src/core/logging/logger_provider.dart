import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

import 'package:smart_beer_aju/src/core/logging/logger_service.dart';
import 'package:smart_beer_aju/src/core/logging/logger_service_impl.dart';

final loggerProvider = Provider<LoggerService>((ref) {
  return LoggerServiceImpl(Logger());
});
