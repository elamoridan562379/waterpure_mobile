class WebUserSession {
  static String uid = '';
  static String name = '';
  static String email = '';
  static String role = '';
  static String stationId = 'station_alpha';
  static String stationName = 'Station Alpha';

  static bool get isLoggedIn => uid.isNotEmpty;

  static void setUser({
    required String uid,
    required String name,
    required String email,
    required String role,
    required String stationId,
    required String stationName,
  }) {
    WebUserSession.uid = uid;
    WebUserSession.name = name;
    WebUserSession.email = email;
    WebUserSession.role = role;
    WebUserSession.stationId = stationId.isEmpty ? 'station_alpha' : stationId;
    WebUserSession.stationName =
        stationName.isEmpty ? 'Station Alpha' : stationName;
  }

  static void clear() {
    uid = '';
    name = '';
    email = '';
    role = '';
    stationId = 'station_alpha';
    stationName = 'Station Alpha';
  }
}
