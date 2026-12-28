import 'package:flutter/material.dart';

import 'notifications.dart';
import 'screens/claims.dart';
import 'screens/home.dart';
import 'screens/policies.dart';
import 'screens/vehicles.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Reminders.init();
  await store.load();
  runApp(const InsureRideApp());
}

class InsureRideApp extends StatelessWidget {
  const InsureRideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'InsureRide',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    // Rebuild the visible tab whenever the saved data changes.
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        body: switch (_tab) {
          0 => HomeScreen(onOpenTab: (i) => setState(() => _tab = i)),
          1 => VehiclesScreen(),
          2 => PoliciesScreen(),
          _ => ClaimsScreen(),
        },
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.directions_car), label: 'Vehicles'),
            NavigationDestination(icon: Icon(Icons.description), label: 'Policies'),
            NavigationDestination(icon: Icon(Icons.car_crash), label: 'Claims'),
          ],
        ),
      ),
    );
  }
}
