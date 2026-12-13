package com.nexauren.imagetools.ui

import android.graphics.Bitmap
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material.icons.filled.CompareArrows
import androidx.compose.material.icons.filled.SwapHoriz
import androidx.compose.material.icons.filled.Tune
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.nexauren.imagetools.media.ImageProcessor
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

@Composable
fun ImageCompareScreen(strings: UiText, onBack: () -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var original by remember { mutableStateOf<Bitmap?>(null) }
    var edited by remember { mutableStateOf<Bitmap?>(null) }
    var loadingOriginal by remember { mutableStateOf(false) }
    var loadingEdited by remember { mutableStateOf(false) }
    var split by rememberSaveable { mutableFloatStateOf(0.5f) }
    var loadError by remember { mutableStateOf<String?>(null) }

    fun load(uri: Uri, isOriginal: Boolean) {
        scope.launch {
            if (isOriginal) loadingOriginal = true else loadingEdited = true
            loadError = null
            val loaded = withContext(Dispatchers.IO) {
                runCatching { ImageProcessor.decode(context, uri, maxEdge = 1800) }.getOrNull()
            }
            if (loaded == null) {
                loadError = strings.get("compare.load.error")
            } else if (isOriginal) {
                original?.let { if (!it.isRecycled) it.recycle() }
                original = loaded
            } else {
                edited?.let { if (!it.isRecycled) it.recycle() }
                edited = loaded
            }
            if (isOriginal) loadingOriginal = false else loadingEdited = false
        }
    }

    val originalPicker = rememberLauncherForActivityResult(
        ActivityResultContracts.PickVisualMedia()
    ) { uri -> if (uri != null) load(uri, true) }

    val editedPicker = rememberLauncherForActivityResult(
        ActivityResultContracts.PickVisualMedia()
    ) { uri -> if (uri != null) load(uri, false) }

    DisposableEffect(original) {
        val owned = original
        onDispose { owned?.let { if (!it.isRecycled) it.recycle() } }
    }
    DisposableEffect(edited) {
        val owned = edited
        onDispose { owned?.let { if (!it.isRecycled) it.recycle() } }
    }

    Column(
        Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onBack) {
                Icon(Icons.Default.ArrowBack, contentDescription = strings.get("back"))
            }
            Column(Modifier.weight(1f)) {
                Text(strings.get("tool.compare.title"), style = MaterialTheme.typography.titleLarge)
                Text(
                    strings.get("tool.compare.subtitle"),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
            Icon(Icons.Default.CompareArrows, null, tint = MaterialTheme.colorScheme.primary)
        }

        Card(
            shape = RoundedCornerShape(24.dp),
            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
        ) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    OutlinedButton(
                        onClick = {
                            originalPicker.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
                        },
                        enabled = !loadingOriginal,
                        modifier = Modifier.weight(1f)
                    ) {
                        Text(if (loadingOriginal) strings.get("processing") else strings.get("compare.original"))
                    }
                    OutlinedButton(
                        onClick = {
                            editedPicker.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
                        },
                        enabled = !loadingEdited,
                        modifier = Modifier.weight(1f)
                    ) {
                        Text(if (loadingEdited) strings.get("processing") else strings.get("compare.edited"))
                    }
                }
                Text(
                    strings.get("compare.instruction"),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }

        if (original != null && edited != null) {
            BoxWithConstraints(
                Modifier.fillMaxWidth()
                    .height(330.dp)
                    .clip(RoundedCornerShape(24.dp))
                    .background(Color(0xFF080D19))
            ) {
                Image(
                    bitmap = original!!.asImageBitmap(),
                    contentDescription = strings.get("compare.original"),
                    modifier = Modifier.fillMaxSize(),
                    contentScale = ContentScale.Fit
                )
                Image(
                    bitmap = edited!!.asImageBitmap(),
                    contentDescription = strings.get("compare.edited"),
                    modifier = Modifier.fillMaxSize().drawWithContent {
                        val cut = size.width * split
                        clipRect(left = cut, top = 0f, right = size.width, bottom = size.height) {
                            this@drawWithContent.drawContent()
                        }
                    },
                    contentScale = ContentScale.Fit
                )
                Box(
                    Modifier.offset(x = maxWidth * split - 1.dp)
                        .fillMaxHeight()
                        .width(2.dp)
                        .background(
                            Brush.verticalGradient(
                                listOf(Color(0xFF67E8F9), Color.White, Color(0xFF8B5CF6))
                            )
                        )
                )
                Surface(
                    Modifier.align(Alignment.TopStart).padding(10.dp),
                    color = Color.Black.copy(alpha = 0.72f),
                    shape = RoundedCornerShape(50)
                ) {
                    Text(strings.get("compare.original"), Modifier.padding(horizontal = 10.dp, vertical = 6.dp), color = Color.White, style = MaterialTheme.typography.labelSmall)
                }
                Surface(
                    Modifier.align(Alignment.TopEnd).padding(10.dp),
                    color = Color.Black.copy(alpha = 0.72f),
                    shape = RoundedCornerShape(50)
                ) {
                    Text(strings.get("compare.edited"), Modifier.padding(horizontal = 10.dp, vertical = 6.dp), color = Color.White, style = MaterialTheme.typography.labelSmall)
                }
            }

            Card(shape = RoundedCornerShape(22.dp)) {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.Tune, null, tint = MaterialTheme.colorScheme.primary)
                        Spacer(Modifier.width(8.dp))
                        Text(strings.get("compare.position"), fontWeight = FontWeight.Bold)
                        Spacer(Modifier.weight(1f))
                        Text("${(split * 100).toInt()}%", color = MaterialTheme.colorScheme.primary, fontWeight = FontWeight.Bold)
                    }
                    Slider(
                        value = split,
                        onValueChange = { split = it },
                        valueRange = 0.05f..0.95f
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        OutlinedButton(
                            onClick = {
                                val previous = original
                                original = edited
                                edited = previous
                            },
                            modifier = Modifier.weight(1f)
                        ) {
                            Icon(Icons.Default.SwapHoriz, null)
                            Spacer(Modifier.width(6.dp))
                            Text(strings.get("compare.swap"))
                        }
                        TextButton(onClick = { split = 0.5f }) {
                            Text(strings.get("reset"))
                        }
                    }
                }
            }
        } else {
            Card(
                modifier = Modifier.fillMaxWidth().height(270.dp),
                shape = RoundedCornerShape(24.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
            ) {
                Column(
                    Modifier.fillMaxSize().padding(24.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.Center
                ) {
                    Icon(Icons.Default.CompareArrows, null, modifier = Modifier.size(48.dp), tint = MaterialTheme.colorScheme.primary)
                    Spacer(Modifier.height(12.dp))
                    Text(strings.get("compare.empty.title"), fontWeight = FontWeight.Bold)
                    Spacer(Modifier.height(5.dp))
                    Text(strings.get("compare.empty.body"), color = MaterialTheme.colorScheme.onSurfaceVariant, style = MaterialTheme.typography.bodySmall)
                }
            }
        }

        loadError?.let {
            Text(it, color = MaterialTheme.colorScheme.error, style = MaterialTheme.typography.bodySmall)
        }

        Row(
            Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.Center,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                strings.get("local"),
                color = MaterialTheme.colorScheme.primary,
                style = MaterialTheme.typography.labelMedium,
                fontWeight = FontWeight.Bold
            )
            Spacer(Modifier.width(6.dp))
            Text("• " + strings.get("compare.privacy"), style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}
