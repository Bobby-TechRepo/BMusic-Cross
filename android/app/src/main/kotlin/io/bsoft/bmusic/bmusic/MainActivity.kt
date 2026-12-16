package io.bsoft.bmusic.bmusic

import com.ryanheise.audioservice.AudioServiceActivity

/**
 * Extends [AudioServiceActivity] so the activity and the playback service share one Flutter
 * engine: the music keeps playing when the activity is gone. The rest of the native code is the
 * plugin in packages/bmusic_android.
 */
class MainActivity : AudioServiceActivity()
