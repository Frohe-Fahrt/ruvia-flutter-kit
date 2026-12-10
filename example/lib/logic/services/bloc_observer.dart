import "package:flutter/foundation.dart";
import "package:flutter_bloc/flutter_bloc.dart";

/// Where every unexpected cubit error ends up. An app shows it and reports it to
/// its crash reporting; the example only logs it.
class MyGlobalObserver extends BlocObserver {
  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    debugPrint("${bloc.runtimeType}: $error");
    super.onError(bloc, error, stackTrace);
  }
}
