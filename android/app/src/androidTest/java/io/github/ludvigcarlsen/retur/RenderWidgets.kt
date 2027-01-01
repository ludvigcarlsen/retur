package io.github.ludvigcarlsen.retur

import android.content.Context
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.RectF
import android.os.Build
import android.view.View
import android.widget.FrameLayout
import android.widget.RemoteViews
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.glance.appwidget.ExperimentalGlanceRemoteViewsApi
import androidx.glance.appwidget.GlanceRemoteViews
import androidx.test.platform.app.InstrumentationRegistry
import kotlinx.coroutines.runBlocking
import org.junit.Test
import java.io.File

@OptIn(ExperimentalGlanceRemoteViewsApi::class)
class RenderWidgets {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val appCtx: Context = instrumentation.targetContext
    private val outDir = File(appCtx.filesDir, "widget-snapshots")

    // Representative sizes across the resize range (widths x heights, dp), covering the
    // responsive breakpoints (controls row appears taller, board adds rows).
    private val tripSizes = sizeGrid(listOf(160, 250, 340), listOf(110, 200, 300))
    private val boardSizes = sizeGrid(listOf(160, 250, 340), listOf(110, 220, 340))

    private fun sizeGrid(widths: List<Int>, heights: List<Int>): List<DpSize> =
        heights.flatMap { h -> widths.map { w -> DpSize(w.dp, h.dp) } }

    @Test
    fun renderAll() {
        outDir.deleteRecursively()
        outDir.mkdirs()

        val success = WidgetState.Success(
            departures = sampleDepartures(),
            fromName = "Carl Berners plass",
            toName = "Tjuvholmen",
            updatedAtMillis = System.currentTimeMillis()
        )
        val message = WidgetState.Message(
            "Carl Berners plass", "Tjuvholmen", appCtx.getString(R.string.widget_no_departures)
        )
        val noData = WidgetState.NoData

        val tripStates = listOf("standard" to success, "nodepartures" to message, "nodata" to noData)
        for ((label, state) in tripStates) for (size in tripSizes) {
            one("trip-$label-${name(size)}", size) { TripWidgetContent(it, state) }
        }
        for ((label, state) in tripStates) for (size in boardSizes) {
            one("board-$label-${name(size)}", size) { TripBoardWidgetContent(it, state) }
        }
    }

    private fun name(size: DpSize) = "${size.width.value.toInt()}x${size.height.value.toInt()}"

    private fun one(name: String, size: DpSize, content: @Composable (Context) -> Unit) {
        for ((night, suffix) in listOf(false to "light", true to "dark")) {
            val ctx = themed(night)
            val rv: RemoteViews = runBlocking {
                GlanceRemoteViews().compose(ctx, size) { content(ctx) }
            }.remoteViews
            lateinit var bmp: Bitmap
            instrumentation.runOnMainSync { bmp = draw(ctx, rv, size) }
            File(outDir, "$name-$suffix.png").outputStream().use {
                bmp.compress(Bitmap.CompressFormat.PNG, 100, it)
            }
        }
    }

    private fun draw(ctx: Context, rv: RemoteViews, size: DpSize): Bitmap {
        val d = ctx.resources.displayMetrics.density
        val w = (size.width.value * d).toInt()
        val h = (size.height.value * d).toInt()
        val view = rv.apply(ctx, FrameLayout(ctx))
        view.measure(
            View.MeasureSpec.makeMeasureSpec(w, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(h, View.MeasureSpec.EXACTLY)
        )
        view.layout(0, 0, w, h)

        val raw = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(raw))

        // Mask to the launcher's rounded-corner radius so it matches a placed widget.
        val radius = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
            ctx.resources.getDimension(android.R.dimen.system_app_widget_background_radius)
        else 16f * d
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        canvas.drawRoundRect(RectF(0f, 0f, w.toFloat(), h.toFloat()), radius, radius, paint)
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        canvas.drawBitmap(raw, 0f, 0f, paint)
        return out
    }

    private fun themed(night: Boolean): Context {
        val config = Configuration(appCtx.resources.configuration)
        config.uiMode = (config.uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or
            (if (night) Configuration.UI_MODE_NIGHT_YES else Configuration.UI_MODE_NIGHT_NO)
        return appCtx.createConfigurationContext(config)
    }

    private fun sampleDepartures(): List<Departure> {
        val now = System.currentTimeMillis()
        return listOf(
            Departure(now + 6 * 60_000, listOf(LegInfo("bus", "21", "Tjuvholmen"), LegInfo("tram", "11", "Majorstuen"))),
            Departure(now + 16 * 60_000, listOf(LegInfo("tram", "11", "Majorstuen"), LegInfo("metro", "3", "Mortensrud"))),
            Departure(now + 30 * 60_000, listOf(LegInfo("metro", "3", "Mortensrud"))),
            Departure(now + 44 * 60_000, listOf(LegInfo("rail", "L1", "Spikkestad"))),
            Departure(now + 58 * 60_000, listOf(LegInfo("bus", "21", "Tjuvholmen")))
        )
    }
}
