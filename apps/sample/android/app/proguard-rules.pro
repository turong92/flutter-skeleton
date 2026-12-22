# The Flutter Gradle plugin adds this file to the release R8 run.

# WorkManager (pulled in by plugins such as the ads SDK) builds its Room database through the no-arg
# constructor of the generated WorkDatabase_Impl. The Room rule `-keep class * extends RoomDatabase`
# keeps the class but, in R8 full mode, not its default constructor, so a release build crashes at
# start ("Failed to create an instance of androidx.work.impl.WorkDatabase"). Verified in another app.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
