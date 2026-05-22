import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import 'firebase_options.dart';

Future<bool> initializeFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    return true;
  } catch (e) {
    print('Firebase initialization failed: $e');
    print('Add your web config to web/index.html or run `flutterfire configure`.');
    return false;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseReady = await initializeFirebase();
  runApp(MyApp(firebaseReady: firebaseReady));
}

class MyApp extends StatelessWidget {
  final bool firebaseReady;

  const MyApp({super.key, required this.firebaseReady});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Dashboard(firebaseReady: firebaseReady),
    );
  }
}

class Dashboard extends StatefulWidget {
  final bool firebaseReady;

  const Dashboard({super.key, required this.firebaseReady});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  DatabaseReference? db;
  bool initialized = false;
  bool failed = false;
  String? failureMessage;

  double temp = 0;
  double ph = 0;
  double tds = 0;
  double turbidity = 0;
  double waterLevel = 0;
  int light = 0;

  @override
  void initState() {
    super.initState();
    _initializeDatabase();
  }

  Future<void> _initializeDatabase() async {
    if (!widget.firebaseReady) {
      setState(() {
        failed = true;
        failureMessage = 'Firebase is not configured for web. Please add web Firebase config.';
      });
      return;
    }

    try {
      db = FirebaseDatabase.instance.ref('aquarium');
      db!.child('sensors').onValue.listen((event) {
        final data = event.snapshot.value as Map?;
        if (data != null) {
          setState(() {
            temp = (data['temp'] ?? 0).toDouble();
            ph = (data['ph'] ?? 0).toDouble();
            tds = (data['tds'] ?? 0).toDouble();
            turbidity = (data['turbidity'] ?? 0).toDouble();
            waterLevel = (data['waterLevel'] ?? 0).toDouble();
            light = (data['light'] ?? 0);
          });
        }
      });
      setState(() {
        initialized = true;
      });
    } catch (e) {
      setState(() {
        failed = true;
        failureMessage = 'Firebase Database could not be initialized: $e';
      });
    }
  }

  void sendCommand(String path, bool value) {
    db?.child('control').child(path).set(value);
  }

  void setFeed() {
    db?.child('control/feed').set(true);
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Scaffold(
        appBar: AppBar(
          title: Text("Smart Aquarium Dashboard"),
          backgroundColor: Colors.blue,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              failureMessage ??
                  'Firebase is not configured for web. Please update web/index.html or run flutterfire configure.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.redAccent),
            ),
          ),
        ),
      );
    }

    if (!initialized) {
      return Scaffold(
        appBar: AppBar(
          title: Text("Smart Aquarium Dashboard"),
          backgroundColor: Colors.blue,
        ),
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text("Smart Aquarium Dashboard"),
        backgroundColor: Colors.blue,
      ),

      body: SingleChildScrollView(
        child: Column(
          children: [

            // ================= SENSOR CARDS =================
            sensorCard("Temperature", "$temp °C"),
            sensorCard("pH Level", "$ph"),
            sensorCard("TDS", "$tds ppm"),
            sensorCard("Turbidity", "$turbidity"),
            sensorCard("Water Level", "$waterLevel cm"),
            sensorCard("Light", "$light"),

            SizedBox(height: 20),

            // ================= CONTROL BUTTONS =================
            Text(
              "Controls",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            SizedBox(height: 10),

            ElevatedButton(
              onPressed: setFeed,
              child: Text("🐟 Feed Now"),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                ElevatedButton(
                  onPressed: () => sendCommand("valve_in", true),
                  child: Text("💧 IN ON"),
                ),

                SizedBox(width: 10),

                ElevatedButton(
                  onPressed: () => sendCommand("valve_in", false),
                  child: Text("IN OFF"),
                ),
              ],
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                ElevatedButton(
                  onPressed: () => sendCommand("valve_out", true),
                  child: Text("🚰 OUT ON"),
                ),

                SizedBox(width: 10),

                ElevatedButton(
                  onPressed: () => sendCommand("valve_out", false),
                  child: Text("OUT OFF"),
                ),
              ],
            ),

            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget sensorCard(String title, String value) {
    return Card(
      margin: EdgeInsets.all(10),
      child: ListTile(
        title: Text(title),
        trailing: Text(
          value,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}