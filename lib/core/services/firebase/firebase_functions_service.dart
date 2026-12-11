import 'package:cloud_functions/cloud_functions.dart';

abstract class FirebaseFunctionsService {
  HttpsCallable callable(String name);
}

class FirebaseFunctionsServiceImpl implements FirebaseFunctionsService {
  final FirebaseFunctions _functions;

  FirebaseFunctionsServiceImpl({FirebaseFunctions? functions})
    : _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'asia-southeast2');

  @override
  HttpsCallable callable(String name) {
    return _functions.httpsCallable(name);
  }
}
