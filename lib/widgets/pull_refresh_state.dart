import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:retur/l10n/l10n.dart';
import 'package:retur/utils/network_failure.dart';
import 'package:retur/widgets/shimmer.dart';
import 'package:retur/widgets/state_message.dart';
import 'package:retur/widgets/tripitemcard.dart';
import 'package:retur/widgets/tripitemskeleton.dart';

import '../models/tripresponse.dart';

class PullRefreshPage extends StatefulWidget {
  final Future<TripResponse?> futureNumbersList;
  final Future<TripResponse?> Function() getTrip;
  final bool includeFirstWalk;
  final double topPadding;

  const PullRefreshPage(
      {super.key,
      required this.futureNumbersList,
      required this.getTrip,
      this.includeFirstWalk = true,
      this.topPadding = 0});

  @override
  State<PullRefreshPage> createState() => _PullRefreshPageState();
}

class _PullRefreshPageState extends State<PullRefreshPage> {
  late Future<TripResponse?> _future = widget.futureNumbersList;

  @override
  void didUpdateWidget(PullRefreshPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.futureNumbersList != oldWidget.futureNumbersList) {
      _future = widget.futureNumbersList;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Shimmer(
              child: ListView.separated(
                padding: EdgeInsets.only(top: widget.topPadding),
                itemCount: 2,
                itemBuilder: (context, index) => const TripCardSkeleton(),
                separatorBuilder: (context, index) => const SizedBox(height: 15),
              ),
            );
          } else if (snapshot.hasError) {
            return StateMessage(
              message: isOfflineFailure(snapshot.error)
                  ? context.l10n.errorOffline
                  : context.l10n.couldntLoadDepartures,
              onRetry: _pullRefresh,
              topPadding: widget.topPadding,
            );
          } else if (!snapshot.hasData) {
            return const SizedBox.shrink();
          }

          List<TripPattern> patterns = snapshot.data!.data.trip.tripPatterns;
          if (!widget.includeFirstWalk) {
            patterns = patterns
                .map((p) => p.withoutAccessWalk())
                .whereType<TripPattern>()
                .toList();
          }

          if (patterns.isEmpty) {
            return StateMessage(
                message: context.l10n.noDepartures,
                topPadding: widget.topPadding);
          }

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              CupertinoSliverRefreshControl(
                onRefresh: _pullRefresh,
              ),
              SliverPadding(
                padding: EdgeInsets.only(top: widget.topPadding),
                sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                        (context, index) => TripCard(patterns: patterns[index]),
                        childCount: patterns.length)),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pullRefresh() async {
    setState(() => _future = widget.getTrip());
    await _future.catchError((_) => null);
  }
}
