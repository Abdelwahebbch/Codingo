import 'package:appwrite/appwrite.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';

/// Holds the configured Appwrite client and its service objects.
class AppwriteService {
  AppwriteService()
      : client = Client()
          ..setEndpoint(AppwriteConstants.endpoint)
          ..setProject(AppwriteConstants.projectId) {
    account = Account(client);
    databases = TablesDB(client);
    storage = Storage(client);
    realtime = Realtime(client);
  }

  final Client client;
  late final Account account;
  late final TablesDB databases;
  late final Storage storage;
  late final Realtime realtime;
}
