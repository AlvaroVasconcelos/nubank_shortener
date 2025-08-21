import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'pump_app.dart';

void registerFallbackValueOnce<T>(T value) {
  registerFallbackValue(value);
}

void setupSharedPreferencesMocks() {
  SharedPreferences.setMockInitialValues({});
}

void resetServiceLocator() {
  GetIt.instance.reset();
}
