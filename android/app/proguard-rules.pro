# Picked up automatically by the Flutter Gradle plugin for release builds.

# Room creates its generated *_Impl database classes by reflection
# (Class.forName). The Google Mobile Ads SDK pulls in WorkManager 2.7 /
# Room 2.2, whose bundled rules don't survive R8 full mode (AGP 8+), so the
# constructor of androidx.work.impl.WorkDatabase_Impl gets stripped and the
# app crashes at startup: "Failed to create an instance of WorkDatabase".
-keep class * extends androidx.room.RoomDatabase { <init>(); }
