#!/data/data/com.termux/files/usr/bin/bash
set -e
mkdir -p ~/KidTrace/.github/workflows
mkdir -p ~/KidTrace/app/src/main/java/com/kidtrace/studio
cd ~/KidTrace
# 1. settings.gradle.kts
cat << 'EOF' > settings.gradle.kts
pluginManagement {
repositories {
google()
mavenCentral()
gradlePluginPortal()
}
}
dependencyResolutionManagement {
repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
repositories {
google()
mavenCentral()
}
}
rootProject.name = "KidTrace"
include(":app")
EOF
# 2. build.gradle.kts (root)
cat << 'EOF' > build.gradle.kts
plugins {
id("com.android.application") version "8.7.2" apply false
id("org.jetbrains.kotlin.android") version "2.0.21" apply false
id("org.jetbrains.kotlin.plugin.compose") version "2.0.21" apply false
}
EOF
# 3. gradle.properties
cat << 'EOF' > gradle.properties
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
android.nonTransitiveRClass=true
EOF
# 4. app/build.gradle.kts
cat << 'EOF' > app/build.gradle.kts
plugins {
id("com.android.application")
id("org.jetbrains.kotlin.android")
id("org.jetbrains.kotlin.plugin.compose")
}
android {
namespace = "com.kidtrace.studio"
compileSdk = 35
defaultConfig {
applicationId = "com.kidtrace.studio"
minSdk = 24
targetSdk = 35
versionCode = 1
versionName = "1.0"
}
buildFeatures {
compose = true
}
compileOptions {
sourceCompatibility = JavaVersion.VERSION_17
targetCompatibility = JavaVersion.VERSION_17
}
kotlinOptions {
jvmTarget = "17"
}
}
dependencies {
implementation(platform("androidx.compose:compose-bom:2024.10.00"))
implementation("androidx.core:core-ktx:1.15.0")
implementation("androidx.activity:activity-compose:1.9.3")
implementation("androidx.compose.ui:ui")
implementation("androidx.compose.material3:material3")
implementation("androidx.compose.material:material-icons-extended")
}
EOF
# 5. app/src/main/AndroidManifest.xml
cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
<application
android:allowBackup="true"
android:label="KidTrace"
android:supportsRtl="true"
android:theme="@android:style/Theme.Material.Light.NoActionBar">
<activity
android:name=".MainActivity"
android:exported="true"
android:configChanges="orientation|screenSize|keyboardHidden">
<intent-filter>
<action android:name="android.intent.action.MAIN" />
<category android:name="android.intent.category.LAUNCHER" />
</intent-filter>
</activity>
</application>
</manifest>
EOF
# 6. .github/workflows/build-apk.yml
cat << 'EOF' > .github/workflows/build-apk.yml
name: Build Debug APK
on:
push:
branches: [ "main" ]
workflow_dispatch:
jobs:
build:
runs-on: ubuntu-latest
steps:
- name: Checkout repository
uses: actions/checkout@v4
- name: Set up JDK 17
uses: actions/setup-java@v4
with:
java-version: "17"
distribution: "temurin"
- name: Set up Gradle
uses: gradle/actions/setup-gradle@v4
- name: Build Debug APK
run: gradle assembleDebug --no-daemon
- name: Upload APK Artifact
uses: actions/upload-artifact@v4
with:
name: KidTrace-APK
path: app/build/outputs/apk/debug/app-debug.apk
EOF
# 7. app/src/main/java/com/kidtrace/studio/MainActivity.kt
cat << 'EOF' > app/src/main/java/com/kidtrace/studio/MainActivity.kt
package com.kidtrace.studio
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin
private val WarmPaperBg = Color(0xFFFFFDF7)
private val SlateDark = Color(0xFF1E293B)
private val SlateMuted = Color(0xFF64748B)
private val SlateBorder = Color(0xFFE2E8F0)
private val GuideFill = Color(0xFFF1F5F9)
private val GuideStroke = Color(0xFF94A3B8)
private val IndigoPrimary = Color(0xFF4F46E5)
private val EmeraldSuccess = Color(0xFF10B981)
private val AmberStar = Color(0xFFFBBF24)
private val CrayonColors = listOf(
Color(0xFF3B82F6),
Color(0xFFEF4444),
Color(0xFF10B981),
Color(0xFFF59E0B),
Color(0xFF8B5CF6)
)
enum class TraceCategory(val label: String) {
LETTERS("ABC"),
NUMBERS("123"),
SHAPES("Shapes")
}
data class TraceItem(
val id: String,
val label: String,
val title: String,
val hint: String
)
private val TRACE_DATA: Map<TraceCategory, List<TraceItem>> = mapOf(
TraceCategory.LETTERS to ('A'..'Z').map { ch ->
TraceItem(
id = ch.toString(),
label = ch.toString(),
title = "Letter $ch",
hint = "Follow the dotted letter"
)
},
TraceCategory.NUMBERS to ('0'..'9').map { num ->
TraceItem(
id = num.toString(),
label = num.toString(),
title = "Number $num",
hint = "Follow the dotted number"
)
},
TraceCategory.SHAPES to listOf(
TraceItem("circle", "Circle", "Circle", "Trace the round circle"),
TraceItem("square", "Square", "Square", "Trace all 4 equal sides"),
TraceItem("triangle", "Triangle", "Triangle", "Trace all 3 sides"),
TraceItem("rectangle", "Rect", "Rectangle", "Trace the long and short sides"),
TraceItem("star", "Star", "Star", "Trace the 5-pointed star"),
TraceItem("heart", "Heart", "Heart", "Trace the heart shape")
)
)
data class NormalizedStroke(
val color: Color,
val points: List<Offset>
)
class MainActivity : ComponentActivity() {
override fun onCreate(savedInstanceState: Bundle?) {
super.onCreate(savedInstanceState)
setContent {
MaterialTheme(
typography = Typography().copy(
displayLarge = Typography().displayLarge.copy(fontFamily = FontFamily.SansSerif),
titleLarge = Typography().titleLarge.copy(fontFamily = FontFamily.SansSerif),
bodyLarge = Typography().bodyLarge.copy(fontFamily = FontFamily.SansSerif),
labelLarge = Typography().labelLarge.copy(fontFamily = FontFamily.SansSerif)
)
) {
Surface(
modifier = Modifier.fillMaxSize(),
color = WarmPaperBg
) {
KidTraceApp()
}
}
}
}
}
@Composable
fun KidTraceApp() {
val scope = rememberCoroutineScope()
val listState = rememberLazyListState()
var currentCategory by remember { mutableStateOf(TraceCategory.LETTERS) }
var currentIndex by remember { mutableIntStateOf(0) }
var selectedColor by remember { mutableStateOf(CrayonColors.first()) }
var strokes by remember { mutableStateOf<List<NormalizedStroke>>(emptyList()) }
var activePoints by remember { mutableStateOf<List<Offset>>(emptyList()) }
var showCelebration by remember { mutableStateOf(false) }
val items = TRACE_DATA[currentCategory].orEmpty()
val currentItem = items.getOrElse(currentIndex) { items.first() }
LaunchedEffect(currentCategory, currentIndex) {
if (items.isNotEmpty()) {
listState.animateScrollToItem(currentIndex)
}
}
fun clearCanvas() {
strokes = emptyList()
activePoints = emptyList()
}
fun playSuccessChime() {
try {
val toneGen = ToneGenerator(AudioManager.STREAM_MUSIC, 70)
toneGen.startTone(ToneGenerator.TONE_PROP_ACK, 180)
} catch (_: Exception) {
}
}
fun handleDone() {
if (showCelebration) return
playSuccessChime()
showCelebration = true
scope.launch {
delay(1300)
showCelebration = false
currentIndex = (currentIndex + 1) % items.size
clearCanvas()
}
}
Column(
modifier = Modifier
.fillMaxSize()
.padding(horizontal = 16.dp, vertical = 14.dp),
verticalArrangement = Arrangement.spacedBy(14.dp)
) {
Row(
modifier = Modifier.fillMaxWidth(),
horizontalArrangement = Arrangement.SpaceBetween,
verticalAlignment = Alignment.CenterVertically
) {
Row(
verticalAlignment = Alignment.CenterVertically,
horizontalArrangement = Arrangement.spacedBy(10.dp)
) {
Box(
modifier = Modifier
.size(46.dp)
.clip(RoundedCornerShape(14.dp))
.background(IndigoPrimary),
contentAlignment = Alignment.Center
) {
Icon(
imageVector = Icons.Rounded.Edit,
contentDescription = null,
tint = Color.White,
modifier = Modifier.size(26.dp)
)
}
Text(
text = "KidTrace",
fontSize = 28.sp,
fontWeight = FontWeight.Bold,
color = SlateDark
)
}
Row(
modifier = Modifier
.clip(RoundedCornerShape(16.dp))
.background(Color(0xFFE2E8F0))
.padding(4.dp),
horizontalArrangement = Arrangement.spacedBy(4.dp)
) {
TraceCategory.entries.forEach { category ->
val isSelected = category == currentCategory
Box(
modifier = Modifier
.clip(RoundedCornerShape(12.dp))
.background(if (isSelected) Color.White else Color.Transparent)
.clickable {
currentCategory = category
currentIndex = 0
clearCanvas()
}
.padding(horizontal = 14.dp, vertical = 8.dp),
contentAlignment = Alignment.Center
) {
Text(
text = category.label,
fontSize = 18.sp,
fontWeight = FontWeight.SemiBold,
color = if (isSelected) IndigoPrimary else SlateMuted
)
}
}
}
}
Row(
modifier = Modifier.fillMaxWidth(),
horizontalArrangement = Arrangement.SpaceBetween,
verticalAlignment = Alignment.CenterVertically
) {
NavSquareButton(
icon = Icons.Rounded.ChevronLeft,
contentDescription = "Previous"
) {
currentIndex = (currentIndex - 1 + items.size) % items.size
clearCanvas()
}
Column(horizontalAlignment = Alignment.CenterHorizontally) {
Text(
text = currentItem.title,
fontSize = 30.sp,
fontWeight = FontWeight.Bold,
color = SlateDark,
textAlign = TextAlign.Center
)
Text(
text = currentItem.hint,
fontSize = 16.sp,
fontWeight = FontWeight.Medium,
color = SlateMuted,
textAlign = TextAlign.Center
)
}
NavSquareButton(
icon = Icons.Rounded.ChevronRight,
contentDescription = "Next"
) {
currentIndex = (currentIndex + 1) % items.size
clearCanvas()
}
}
Box(
modifier = Modifier
.fillMaxWidth()
.weight(1f)
.shadow(6.dp, RoundedCornerShape(26.dp))
.clip(RoundedCornerShape(26.dp))
.background(Color.White)
.border(4.dp, SlateBorder, RoundedCornerShape(26.dp))
) {
Canvas(
modifier = Modifier
.fillMaxSize()
.pointerInput(currentCategory, currentIndex, selectedColor) {
detectDragGestures(
onDragStart = { offset ->
val normalized = Offset(
x = (offset.x / size.width).coerceIn(0f, 1f),
y = (offset.y / size.height).coerceIn(0f, 1f)
)
activePoints = listOf(normalized)
},
onDrag = { change, _ ->
change.consume()
val normalized = Offset(
x = (change.position.x / size.width).coerceIn(0f, 1f),
y = (change.position.y / size.height).coerceIn(0f, 1f)
)
activePoints = activePoints + normalized
},
onDragEnd = {
if (activePoints.isNotEmpty()) {
strokes = strokes + NormalizedStroke(selectedColor, activePoints)
activePoints = emptyList()
}
},
onDragCancel = {
activePoints = emptyList()
}
)
}
) {
drawLine(Color(0xFFE2E8F0), Offset(0f, size.height * 0.25f), Offset(size.width, size.height * 0.25f), strokeWidth = 2f)
drawLine(Color(0xFFCBD5E1), Offset(0f, size.height * 0.50f), Offset(size.width, size.height * 0.50f), strokeWidth = 3f)
drawLine(Color(0xFFE2E8F0), Offset(0f, size.height * 0.75f), Offset(size.width, size.height * 0.75f), strokeWidth = 2f)
drawGuide(currentCategory, currentItem.id)
val strokeWidth = (min(size.width, size.height) * 0.048f).coerceAtLeast(18f)
strokes.forEach { stroke ->
drawNormalizedStroke(stroke.color, stroke.points, strokeWidth)
}
if (activePoints.isNotEmpty()) {
drawNormalizedStroke(selectedColor, activePoints, strokeWidth)
}
}
AnimatedVisibility(
visible = showCelebration,
enter = fadeIn(),
exit = fadeOut(),
modifier = Modifier.fillMaxSize()
) {
val scale by animateFloatAsState(
targetValue = if (showCelebration) 1f else 0.7f,
animationSpec = spring(dampingRatio = Spring.DampingRatioMediumBouncy),
label = "celebrationScale"
)
Box(
modifier = Modifier
.fillMaxSize()
.background(Color.White.copy(alpha = 0.78f)),
contentAlignment = Alignment.Center
) {
Column(
modifier = Modifier
.scale(scale)
.clip(RoundedCornerShape(28.dp))
.background(Color.White)
.border(4.dp, Color(0xFFFCD34D), RoundedCornerShape(28.dp))
.padding(horizontal = 36.dp, vertical = 24.dp),
horizontalAlignment = Alignment.CenterHorizontally
) {
Icon(
imageVector = Icons.Rounded.Star,
contentDescription = "Star",
tint = AmberStar,
modifier = Modifier.size(72.dp)
)
Spacer(modifier = Modifier.height(6.dp))
Text(
text = "Great Job!",
fontSize = 32.sp,
fontWeight = FontWeight.Bold,
color = SlateDark
)
}
}
}
}
Row(
modifier = Modifier
.fillMaxWidth()
.clip(RoundedCornerShape(22.dp))
.background(Color.White)
.border(2.dp, SlateBorder, RoundedCornerShape(22.dp))
.padding(horizontal = 12.dp, vertical = 10.dp),
horizontalArrangement = Arrangement.SpaceBetween,
verticalAlignment = Alignment.CenterVertically
) {
Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
CrayonColors.forEach { color ->
val isSelected = color == selectedColor
Box(
modifier = Modifier
.size(40.dp)
.clip(CircleShape)
.background(color)
.border(
width = if (isSelected) 4.dp else 0.dp,
color = if (isSelected) SlateDark else Color.Transparent,
shape = CircleShape
)
.clickable { selectedColor = color }
)
}
}
Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
Button(
onClick = { clearCanvas() },
colors = ButtonDefaults.buttonColors(
containerColor = Color(0xFFF1F5F9),
contentColor = SlateDark
),
shape = RoundedCornerShape(16.dp),
contentPadding = PaddingValues(horizontal = 14.dp, vertical = 10.dp)
) {
Icon(Icons.Rounded.DeleteOutline, contentDescription = null, modifier = Modifier.size(22.dp))
Spacer(modifier = Modifier.width(6.dp))
Text("Clear", fontSize = 18.sp, fontWeight = FontWeight.SemiBold)
}
Button(
onClick = { handleDone() },
colors = ButtonDefaults.buttonColors(
containerColor = EmeraldSuccess,
contentColor = Color.White
),
shape = RoundedCornerShape(16.dp),
contentPadding = PaddingValues(horizontal = 16.dp, vertical = 10.dp)
) {
Icon(Icons.Rounded.Check, contentDescription = null, modifier = Modifier.size(22.dp))
Spacer(modifier = Modifier.width(6.dp))
Text("Done!", fontSize = 18.sp, fontWeight = FontWeight.Bold)
}
}
}
LazyRow(
state = listState,
horizontalArrangement = Arrangement.spacedBy(10.dp),
contentPadding = PaddingValues(horizontal = 2.dp),
modifier = Modifier.fillMaxWidth()
) {
itemsIndexed(items) { idx, item ->
val isSelected = idx == currentIndex
Box(
modifier = Modifier
.height(54.dp)
.widthIn(min = if (currentCategory == TraceCategory.SHAPES) 84.dp else 54.dp)
.clip(RoundedCornerShape(16.dp))
.background(if (isSelected) IndigoPrimary else Color.White)
.border(
width = 2.dp,
color = if (isSelected) Color(0xFF4338CA) else SlateBorder,
shape = RoundedCornerShape(16.dp)
)
.clickable {
currentIndex = idx
clearCanvas()
}
.padding(horizontal = 14.dp),
contentAlignment = Alignment.Center
) {
Text(
text = item.label,
fontSize = 22.sp,
fontWeight = FontWeight.Bold,
color = if (isSelected) Color.White else SlateDark
)
}
}
}
}
}
@Composable
private fun NavSquareButton(
icon: androidx.compose.ui.graphics.vector.ImageVector,
contentDescription: String,
onClick: () -> Unit
) {
Box(
modifier = Modifier
.size(52.dp)
.clip(RoundedCornerShape(16.dp))
.background(Color.White)
.border(2.dp, SlateBorder, RoundedCornerShape(16.dp))
.clickable(onClick = onClick),
contentAlignment = Alignment.Center
) {
Icon(
imageVector = icon,
contentDescription = contentDescription,
tint = SlateDark,
modifier = Modifier.size(32.dp)
)
}
}
private fun DrawScope.drawNormalizedStroke(color: Color, points: List<Offset>, strokeWidth: Float) {
if (points.isEmpty()) return
if (points.size == 1) {
drawCircle(
color = color,
radius = strokeWidth / 2f,
center = Offset(points[0].x * size.width, points[0].y * size.height)
)
return
}
val path = Path().apply {
moveTo(points[0].x * size.width, points[0].y * size.height)
for (i in 1 until points.size) {
lineTo(points[i].x * size.width, points[i].y * size.height)
}
}
drawPath(
path = path,
color = color,
style = Stroke(
width = strokeWidth,
cap = StrokeCap.Round,
join = StrokeJoin.Round
)
)
}
private fun DrawScope.drawGuide(category: TraceCategory, id: String) {
val cx = size.width / 2f
val cy = size.height / 2f
val minDim = min(size.width, size.height)
if (category == TraceCategory.LETTERS || category == TraceCategory.NUMBERS) {
val textSizePx = minDim * 0.68f
drawIntoCanvas { canvas ->
val nativeCanvas = canvas.nativeCanvas
val fillPaint = android.graphics.Paint().apply {
isAntiAlias = true
textSize = textSizePx
textAlign = android.graphics.Paint.Align.CENTER
typeface = android.graphics.Typeface.create(android.graphics.Typeface.SANS_SERIF, android.graphics.Typeface.BOLD)
style = android.graphics.Paint.Style.FILL
color = GuideFill.toArgb()
}
val strokePaint = android.graphics.Paint().apply {
isAntiAlias = true
textSize = textSizePx
textAlign = android.graphics.Paint.Align.CENTER
typeface = android.graphics.Typeface.create(android.graphics.Typeface.SANS_SERIF, android.graphics.Typeface.BOLD)
style = android.graphics.Paint.Style.STROKE
strokeWidth = (minDim * 0.015f).coerceAtLeast(6f)
strokeCap = android.graphics.Paint.Cap.ROUND
strokeJoin = android.graphics.Paint.Join.ROUND
color = GuideStroke.toArgb()
pathEffect = android.graphics.DashPathEffect(
floatArrayOf((minDim * 0.032f).coerceAtLeast(16f), (minDim * 0.026f).coerceAtLeast(14f)),
0f
)
}
val baseline = cy - (fillPaint.descent() + fillPaint.ascent()) / 2f
nativeCanvas.drawText(id, cx, baseline, fillPaint)
nativeCanvas.drawText(id, cx, baseline, strokePaint)
}
} else {
val r = minDim * 0.34f
val path = Path().apply {
when (id) {
"circle" -> addOval(
androidx.compose.ui.geometry.Rect(cx - r, cy - r, cx + r, cy + r)
)
"square" -> addRoundRect(
androidx.compose.ui.geometry.RoundRect(
cx - r * 0.88f, cy - r * 0.88f, cx + r * 0.88f, cy + r * 0.88f,
CornerRadius(16f, 16f)
)
)
"rectangle" -> addRoundRect(
androidx.compose.ui.geometry.RoundRect(
cx - r * 1.15f, cy - r * 0.68f, cx + r * 1.15f, cy + r * 0.68f,
CornerRadius(16f, 16f)
)
)
"triangle" -> {
moveTo(cx, cy - r * 0.95f)
lineTo(cx + r * 0.98f, cy + r * 0.8f)
lineTo(cx - r * 0.98f, cy + r * 0.8f)
close()
}
"star" -> {
val spikes = 5
val outerR = r * 1.02f
val innerR = r * 0.45f
var rot = (PI / 2.0) * 3.0
val step = PI / spikes
moveTo(cx, cy - outerR)
for (i in 0 until spikes) {
lineTo(cx + (cos(rot) * outerR).toFloat(), cy + (sin(rot) * outerR).toFloat())
rot += step
lineTo(cx + (cos(rot) * innerR).toFloat(), cy + (sin(rot) * innerR).toFloat())
rot += step
}
close()
}
"heart" -> {
val topY = cy - r * 0.25f
moveTo(cx, cy + r * 0.92f)
cubicTo(cx - r * 1.35f, cy + r * 0.1f, cx - r * 1.1f, cy - r * 1.05f, cx, topY)
cubicTo(cx + r * 1.1f, cy - r * 1.05f, cx + r * 1.35f, cy + r * 0.1f, cx, cy + r * 0.92f)
close()
}
}
}
drawPath(path = path, color = GuideFill)
drawPath(
path = path,
color = GuideStroke,
style = Stroke(
width = (minDim * 0.018f).coerceAtLeast(8f),
cap = StrokeCap.Round,
join = StrokeJoin.Round,
pathEffect = PathEffect.dashPathEffect(
floatArrayOf((minDim * 0.036f).coerceAtLeast(18f), (minDim * 0.03f).coerceAtLeast(16f)),
0f
)
)
)
}
}
EOF
echo "✅ All 7 files created in ~/KidTrace!"
