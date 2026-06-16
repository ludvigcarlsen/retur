import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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
            return ListView.separated(
              padding: EdgeInsets.only(top: widget.topPadding),
              itemCount: 2,
              itemBuilder: (context, index) => const TripCardSkeleton(),
              separatorBuilder: (context, index) => const SizedBox(height: 15),
            );
          } else if (snapshot.hasError) {
            return Text(snapshot.error.toString());
          } else if (!snapshot.hasData) {
            return Container();
          }

          List<TripPattern> patterns = snapshot.data!.data.trip.tripPatterns;
          if (!widget.includeFirstWalk) {
            patterns = patterns
                .map((p) => p.withoutAccessWalk())
                .whereType<TripPattern>()
                .toList();
          }

          if (patterns.isEmpty) {
            return const Text("No departures found");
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
    const delayDuration = Duration(seconds: 1);
    final result =
        await Future.wait([widget.getTrip(), Future.delayed(delayDuration)]);

    if (result[0] != null) {
      setState(() {
        _future = Future.value(result[0]);
      });
    }
  }
}
