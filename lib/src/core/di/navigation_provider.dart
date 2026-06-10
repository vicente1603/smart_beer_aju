import 'package:smart_beer_aju/src/core/notifiers/navigation_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final navigationNotifierProvider = NotifierProvider<NavigationNotifier, int>(
  NavigationNotifier.new,
);
