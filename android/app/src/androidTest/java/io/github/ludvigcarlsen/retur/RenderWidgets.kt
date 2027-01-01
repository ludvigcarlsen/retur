package io.github.ludvigcarlsen.retur

import android.content.Context
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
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

    private val small = DpSize(170.dp, 170.dp)
    private val medium = DpSize(250.dp, 150.dp)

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

        one("trip-small-standard", small) { TripWidgetContent(it, success) }
        one("trip-small-nodepartures", small) { TripWidgetContent(it, message) }
        one("trip-small-nodata", small) { TripWidgetContent(it, noData) }
        one("trip-medium-standard", medium) { TripWidgetContent(it, success) }
        one("trip-medium-nodepartures", medium) { TripWidgetContent(it, message) }
        one("board-small-standard", small) { TripBoardWidgetContent(it, success) }
        one("board-medium-standard", medium) { TripBoardWidgetContent(it, success) }
        one("board-medium-nodepartures", medium) { TripBoardWidgetContent(it, message) }
        one("board-medium-nodata", medium) { TripBoardWidgetContent(it, noData) }
    }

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
        val parent = FrameLayout(ctx)
        val view = rv.apply(ctx, parent)
        view.measure(
            View.MeasureSpec.makeMeasureSpec(w, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(h, View.MeasureSpec.EXACTLY)
        )
        view.layout(0, 0, w, h)
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bmp))
        return bmp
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
            Departure(now + 30 * 60_000, listOf(LegInfo("metro", "3", "Mortensrud")))
        )
    }
}
