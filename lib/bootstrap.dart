import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/logger.dart';
import 'core/service_locator.dart' as di;
import 'core/service_locator.dart';

class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    super.onError(bloc, error, stackTrace);

    sl<AppLogger>().e(
      'onError(${bloc.runtimeType}, $error, $stackTrace)',
    );
  }
}

Future<void> bootstrap(Widget Function() app) async {
  WidgetsFlutterBinding.ensureInitialized();

  Bloc.observer = const AppBlocObserver();
  await di.init();

  FlutterError.onError = (details) {
    sl<AppLogger>().e(
      details.exceptionAsString(),
      stackTrace: details.stack,
    );
  };
  runApp(app());
}
