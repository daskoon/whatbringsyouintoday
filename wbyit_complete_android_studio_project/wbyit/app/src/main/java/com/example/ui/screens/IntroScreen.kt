package com.example.ui.screens

import android.media.MediaPlayer
import android.net.Uri
import android.widget.FrameLayout
import android.widget.VideoView
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.VolumeMute
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.SkipNext
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.example.R
import com.example.audio.SoundEngine

@Composable
fun IntroScreen(
    soundEngine: SoundEngine,
    onFinishIntro: () -> Unit,
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current

    var isPlaying by remember { mutableStateOf(true) }
    var isVideoPrepared by remember { mutableStateOf(false) }
    var soundEnabled by remember { mutableStateOf(soundEngine.isEnabled) }
    var showPauseOverlay by remember { mutableStateOf(false) }

    var videoViewRef by remember { mutableStateOf<VideoView?>(null) }
    var mediaPlayerRef by remember { mutableStateOf<MediaPlayer?>(null) }

    // Make sure background synthetic music / fanfare is stopped
    LaunchedEffect(Unit) {
        soundEngine.stopIntroMusic()
    }

    // Observe Android Activity / Fragment Lifecycle
    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            when (event) {
                Lifecycle.Event.ON_PAUSE -> {
                    videoViewRef?.pause()
                    isPlaying = false
                }
                Lifecycle.Event.ON_RESUME -> {
                    if (isVideoPrepared) {
                        videoViewRef?.start()
                        isPlaying = true
                    }
                }
                Lifecycle.Event.ON_DESTROY -> {
                    videoViewRef?.stopPlayback()
                    soundEngine.stopIntroMusic()
                }
                else -> {}
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose {
            lifecycleOwner.lifecycle.removeObserver(observer)
            videoViewRef?.stopPlayback()
            soundEngine.stopIntroMusic()
        }
    }

    Box(
        modifier = modifier
            .fillMaxSize()
            .background(Color.Black)
            .clickable(
                interactionSource = remember { MutableInteractionSource() },
                indication = null
            ) {
                // Tap to toggle Play / Pause
                videoViewRef?.let { vv ->
                    if (vv.isPlaying) {
                        vv.pause()
                        isPlaying = false
                        showPauseOverlay = true
                    } else {
                        vv.start()
                        isPlaying = true
                        showPauseOverlay = false
                    }
                }
            }
            .testTag("intro_screen_container")
    ) {
        // Native Hardware Accelerated Video Player
        AndroidView(
            factory = { ctx ->
                VideoView(ctx).apply {
                    layoutParams = FrameLayout.LayoutParams(
                        FrameLayout.LayoutParams.MATCH_PARENT,
                        FrameLayout.LayoutParams.MATCH_PARENT
                    ).apply {
                        gravity = android.view.Gravity.CENTER
                    }

                    val videoUri = Uri.parse("android.resource://${ctx.packageName}/${R.raw.intro_video}")
                    setVideoURI(videoUri)

                    setOnPreparedListener { mp ->
                        mediaPlayerRef = mp
                        isVideoPrepared = true
                        mp.isLooping = false
                        if (!soundEnabled) {
                            mp.setVolume(0f, 0f)
                        } else {
                            mp.setVolume(1f, 1f)
                        }
                        start()
                        isPlaying = true
                    }

                    setOnCompletionListener {
                        onFinishIntro()
                    }

                    setOnErrorListener { _, what, extra ->
                        android.util.Log.e("IntroScreen", "Video playback error: what=$what, extra=$extra")
                        onFinishIntro()
                        true
                    }

                    videoViewRef = this
                }
            },
            update = { vv ->
                mediaPlayerRef?.let { mp ->
                    if (soundEnabled) {
                        mp.setVolume(1f, 1f)
                    } else {
                        mp.setVolume(0f, 0f)
                    }
                }
            },
            modifier = Modifier
                .fillMaxSize()
                .align(Alignment.Center)
                .testTag("intro_video_view")
        )

        // Loading spinner before video starts
        if (!isVideoPrepared) {
            CircularProgressIndicator(
                color = Color(0xFFFFE600),
                modifier = Modifier
                    .size(48.dp)
                    .align(Alignment.Center)
                    .testTag("intro_loading_indicator")
            )
        }

        // Tap-to-pause feedback icon
        AnimatedVisibility(
            visible = showPauseOverlay && !isPlaying,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier.align(Alignment.Center)
        ) {
            Box(
                modifier = Modifier
                    .size(72.dp)
                    .clip(CircleShape)
                    .background(Color.Black.copy(alpha = 0.65f)),
                contentAlignment = Alignment.Center
            ) {
                Icon(
                    imageVector = Icons.Filled.PlayArrow,
                    contentDescription = "Resume",
                    tint = Color(0xFFFFE600),
                    modifier = Modifier.size(44.dp)
                )
            }
        }

        // TOP HUD BAR: Audio Mute Toggle + SKIP INTRO Button
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = 20.dp, start = 16.dp, end = 16.dp)
                .align(Alignment.TopCenter),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            // Mute / Unmute Button
            IconButton(
                onClick = {
                    soundEnabled = !soundEnabled
                    soundEngine.isEnabled = soundEnabled
                    mediaPlayerRef?.let { mp ->
                        if (soundEnabled) {
                            mp.setVolume(1f, 1f)
                        } else {
                            mp.setVolume(0f, 0f)
                        }
                    }
                },
                modifier = Modifier
                    .size(42.dp)
                    .clip(CircleShape)
                    .background(Color(0xFF0F172A).copy(alpha = 0.85f))
                    .testTag("intro_sound_toggle")
            ) {
                Icon(
                    imageVector = if (soundEnabled) Icons.AutoMirrored.Filled.VolumeUp else Icons.AutoMirrored.Filled.VolumeMute,
                    contentDescription = if (soundEnabled) "Mute Video" else "Unmute Video",
                    tint = if (soundEnabled) Color(0xFFFFE600) else Color(0xFF94A3B8),
                    modifier = Modifier.size(22.dp)
                )
            }

            // SKIP INTRO Button
            Button(
                onClick = {
                    videoViewRef?.stopPlayback()
                    soundEngine.stopIntroMusic()
                    onFinishIntro()
                },
                colors = ButtonDefaults.buttonColors(
                    containerColor = Color(0xFFFFE600),
                    contentColor = Color(0xFF0F172A)
                ),
                shape = RoundedCornerShape(12.dp),
                contentPadding = PaddingValues(horizontal = 16.dp, vertical = 10.dp),
                elevation = ButtonDefaults.buttonElevation(defaultElevation = 4.dp),
                modifier = Modifier.testTag("skip_intro_button")
            ) {
                Icon(
                    imageVector = Icons.Filled.SkipNext,
                    contentDescription = null,
                    tint = Color(0xFF0F172A),
                    modifier = Modifier.size(18.dp)
                )
                Spacer(modifier = Modifier.width(6.dp))
                Text(
                    text = "SKIP INTRO",
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Black,
                    letterSpacing = 0.5.sp
                )
            }
        }
    }
}
