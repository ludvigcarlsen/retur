package io.github.ludvigcarlsen.retur

import android.content.Context
import android.location.Location
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import com.google.android.gms.tasks.CancellationTokenSource
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import es.antonborri.home_widget.HomeWidgetPlugin
import kotlin.coroutines.resume
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull

private const val ROUTINE_RADIUS_METERS = 300.0

// Stored Flutter shapes (subset). Gson ignores unknown keys, so StopPlace is
// reused for a place's stop (its `category` field is dropped).
private data class StoredPlace(val id: String, val label: String?, val stop: StopPlace)

private data class StoredJourney(
    val id: String?,
    val fromPlaceId: String,
    val toPlaceId: String,
    val order: Int = 0,
    val filter: TripFilter,
    val settings: TripSettings
)

/**
 * Routine v2: the widget resolves which trip to show from the device's current
 * location + the saved journeys (mirrors the Flutter/iOS resolver). Returns null
 * when Routine is off, there's no fix, or nothing to show — the caller then keeps
 * the manually-activated trip.
 */
object RoutineResolver {
    private val gson = Gson()

    suspend fun resolve(context: Context): TripData? {
        val prefs = HomeWidgetPlugin.getData(context)
        if (!prefs.getBoolean("routineEnabled", false)) return null
        // Bounded so a slow/absent fix can't hang the widget update.
        val location = withTimeoutOrNull(3_000) { currentLocation(context) } ?: return null

        val places = parseList<StoredPlace>(prefs.getString("places", null))
        val journeys = parseList<StoredJourney>(prefs.getString("journeys", null))
        val byId = places.associateBy { it.id }
        val activeId = prefs.getString("activeId", null)

        // At a saved place → that place's journey (anchor-direction flip).
        val here = nearestPlace(location, places)
        if (here != null) {
            val journey = journeyForAnchor(journeys, here.id, activeId) ?: return null
            val outbound = here.id == journey.fromPlaceId
            val from = byId[if (outbound) journey.fromPlaceId else journey.toPlaceId] ?: return null
            val to = byId[if (outbound) journey.toPlaceId else journey.fromPlaceId] ?: return null
            return TripData(stop(from), stop(to), journey.settings, journey.filter)
        }

        // Away → way home. Suppress the degenerate home→home (home not a journey
        // endpoint) by leaving the widget as-is.
        val home = prefs.getString("homePlaceId", null)?.let { byId[it] } ?: return null
        if (distanceTo(location, home.stop) <= ROUTINE_RADIUS_METERS) return null
        val origin = StopPlace(id = "", name = "Current location", latitude = location.latitude, longitude = location.longitude)
        return TripData(origin, stop(home), TripSettings(true), TripFilter(ExcludeModes(emptySet()), 4.8))
    }

    private inline fun <reified T> parseList(json: String?): List<T> {
        if (json == null) return emptyList()
        val type = TypeToken.getParameterized(List::class.java, T::class.java).type
        return try {
            gson.fromJson<List<T>>(json, type) ?: emptyList()
        } catch (e: Exception) {
            emptyList()
        }
    }

    private fun nearestPlace(location: Location, places: List<StoredPlace>): StoredPlace? {
        var best: StoredPlace? = null
        var bestDistance = ROUTINE_RADIUS_METERS
        for (p in places) {
            val d = distanceTo(location, p.stop)
            if (d <= bestDistance) {
                bestDistance = d
                best = p
            }
        }
        return best
    }

    private fun journeyForAnchor(journeys: List<StoredJourney>, placeId: String, activeId: String?): StoredJourney? {
        val anchored = journeys.filter { it.fromPlaceId == placeId || it.toPlaceId == placeId }
        if (anchored.isEmpty()) return null
        return anchored.firstOrNull { it.id == activeId } ?: anchored.minByOrNull { it.order }
    }

    // Show the place's display name (label ?: stop name) as the widget header,
    // like the app; routing uses the id + coordinates regardless.
    private fun stop(p: StoredPlace): StopPlace =
        StopPlace(p.stop.id, p.label ?: p.stop.name, p.stop.latitude, p.stop.longitude)

    private fun distanceTo(location: Location, stop: StopPlace): Double {
        val result = FloatArray(1)
        Location.distanceBetween(location.latitude, location.longitude, stop.latitude, stop.longitude, result)
        return result[0].toDouble()
    }

    private suspend fun currentLocation(context: Context): Location? =
        suspendCancellableCoroutine { cont ->
            try {
                LocationServices.getFusedLocationProviderClient(context)
                    .getCurrentLocation(Priority.PRIORITY_BALANCED_POWER_ACCURACY, CancellationTokenSource().token)
                    .addOnSuccessListener { cont.resume(it) }
                    .addOnFailureListener { cont.resume(null) }
            } catch (e: SecurityException) {
                cont.resume(null)
            }
        }
}
