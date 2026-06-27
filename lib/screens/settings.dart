import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:retur/screens/favorites.dart';
import 'package:retur/screens/routine.dart';
import 'package:retur/walkthrough/walkthrough.dart';

/// App-level settings, distinct from the per-journey filter/settings that live
/// inside a journey.
class Settings extends StatelessWidget {
  const Settings({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: ListView(
        children: [
          ListTile(
            leading: SvgPicture.asset('assets/house.svg', height: 24),
            title: const Text("My places"),
            subtitle: const Text("Home, work and other favorites"),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const FavoritesPage())),
          ),
          ListTile(
            leading: SvgPicture.asset('assets/pin.svg', height: 24),
            title: const Text("Routine"),
            subtitle: const Text("Show the way home based on your location"),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const RoutinePage())),
          ),
          ListTile(
            leading: const Icon(Icons.smartphone),
            title: const Text("How to add a widget"),
            subtitle: const Text("A quick walkthrough"),
            onTap: () => openAddWidget(context),
          ),
        ],
      ),
    );
  }
}
