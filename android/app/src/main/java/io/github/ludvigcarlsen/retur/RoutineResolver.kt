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

    data class Resolved(val trip: TripData, val journeyId: String?)

    private data class ChannelTrip(
        val from: StopPlace,
        val to: StopPlace,
        val settings: TripSettings,
        val filter: TripFilter,
        val journeyId: String?
    )

    suspend fun resolve(context: Context): TripData? {
        if (!HomeWidgetPlugin.getData(context).getBoolean("routineEnabled", false)) return null
        // Bounded so a slow/absent fix can't hang the widget update.
        val location = withTimeoutOrNull(3_000) { currentLocation(context) } ?: return null
        return resolveAt(context, location.latitude, location.longitude)?.trip
    }

    // Pure rule over [latitude]/[longitude] and the saved journeys, shared by the
    // widget (its own fix) and the app (passes the foreground fix over the channel).
    fun resolveAt(context: Context, latitude: Double, longitude: Double): Resolved? {
        val prefs = HomeWidgetPlugin.getData(context)
        if (!prefs.getBoolean("routineEnabled", false)) return null

        val places = parseList<StoredPlace>(prefs.getString("places", null))
        val journeys = parseList<StoredJourney>(prefs.getString("journeys", null))
        val byId = places.associateBy { it.id }
        val activeId = prefs.getString("activeId", null)

        // At a saved place → that place's journey (anchor-direction flip).
        val here = nearestPlace(latitude, longitude, places)
        if (here != null) {
            val journey = journeyForAnchor(journeys, here.id, activeId) ?: return null
            val outbound = here.id == journey.fromPlaceId
            val from = byId[if (outbound) journey.fromPlaceId else journey.toPlaceId] ?: return null
            val to = byId[if (outbound) journey.toPlaceId else journey.fromPlaceId] ?: return null
            return Resolved(TripData(stop(from), stop(to), journey.settings, journey.filter), journey.id)
        }

        // Away → way home. (If Entur returns no trip — e.g. too close to walk — the
        // widget shows its no-trips state; the manual trip is untouched.)
        val home = prefs.getString("homePlaceId", null)?.let { byId[it] } ?: return null
        val origin = StopPlace(id = "", name = "Your location", latitude = latitude, longitude = longitude)
        return Resolved(TripData(origin, stop(home), TripSettings(true), TripFilter(ExcludeModes(emptySet()), 4.8)), null)
    }

    fun resolveJson(context: Context, latitude: Double, longitude: Double): String? =
        resolveAt(context, latitude, longitude)?.let {
            gson.toJson(ChannelTrip(it.trip.from, it.trip.to, it.trip.settings, it.trip.filter, it.journeyId))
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

    private fun nearestPlace(latitude: Double, longitude: Double, places: List<StoredPlace>): StoredPlace? {
        var best: StoredPlace? = null
        var bestDistance = ROUTINE_RADIUS_METERS
        for (p in places) {
            val d = distanceTo(latitude, longitude, p.stop)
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

    private fun distanceTo(latitude: Double, longitude: Double, stop: StopPlace): Double {
        val result = FloatArray(1)
        Location.distanceBetween(latitude, longitude, stop.latitude, stop.longitude, result)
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
