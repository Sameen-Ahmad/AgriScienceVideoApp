

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:battery_plus/battery_plus.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? weatherData;
  String? selectedZone;
  String _currentLocation = '';
  Set<String> completedZones = {};
  final List<String> zones = ['East Zone', 'West Zone', 'South Zone', 'North Zone'];

  @override
  void initState() {
    super.initState();
    _requestPermissions().then((_) {
      _fetchLocation();
      getBatteryInfo();
    });
  }

  // @override
  // void initState() {
  //   super.initState();
  //
  //   _requestPermissions().then((_) async {
  //     final position = await _fetchLocation(); // ✅ Now works!
  //     print("❌ data of location position : $position");
  //     sendUserDeviceInfoWithLocation(position);
  //   });
  // }

  Future<void> getBatteryInfo() async {
    final battery = Battery();

    int batteryLevel = await battery.batteryLevel;
    BatteryState batteryState = await battery.batteryState;
    bool isCharging = batteryState == BatteryState.charging || batteryState == BatteryState.full;

    print('🔋 Battery Level: $batteryLevel%');
    print('⚡ Is Charging: $isCharging');
  }

  Future<void> _requestPermissions() async {
    if (await Permission.camera.request().isDenied) {
      print("❌ Camera permission denied");
      return;
    }

    if (await Permission.microphone.request().isDenied) {
      print("❌ Microphone permission denied");
      return;
    }

    if (await Permission.storage.request().isDenied) {
      print("❌ Storage permission denied");
      return;
    }

    if (await Permission.locationWhenInUse.request().isDenied) {
      print("❌ Location permission denied");
      return;
    }

    print("✅ All permissions granted");
  }




  // Future<Position?> getCurrentLocation() async {
  //   bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
  //   if (!serviceEnabled) {
  //     return Future.error('Location services are disabled.');
  //   }
  //
  //   LocationPermission permission = await Geolocator.checkPermission();
  //   if (permission == LocationPermission.denied) {
  //     permission = await Geolocator.requestPermission();
  //     if (permission == LocationPermission.denied) {
  //       return Future.error('Location permission denied.');
  //     }
  //   }
  //
  //   if (permission == LocationPermission.deniedForever) {
  //     return Future.error('Location permission permanently denied.');
  //   }
  //
  //   return await Geolocator.getCurrentPosition(
  //     desiredAccuracy: LocationAccuracy.best,
  //     forceAndroidLocationManager: true,
  //   );
  // }

  Future<Position?> getCurrentLocation(BuildContext context) async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // 🔔 Show dialog when location is off
      _showLocationDialog(context);
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permission denied.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error('Location permission permanently denied.');
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.best,
    );
  }

  void _showLocationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Enable Location"),
        content: Text("Location services are disabled. Please enable them."),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await Geolocator.openLocationSettings(); // ✅ Opens device location settings
            },
            child: Text("Open Settings"),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
            },
            child: Text("Cancel"),
          ),
        ],
      ),
    );
  }


  Future<Position?> _fetchLocation() async {
    print("📍 Fetching location...");
    try {
      Position? position = await getCurrentLocation(context);
      if (position != null) {
        print("✅ Latitude: ${position.latitude}, Longitude: ${position.longitude}, accuracy: ${position.accuracy}");

        setState(() {
         // _currentLocation = "Lat: ${position.latitude}, Lng: ${position.longitude}";
          _currentLocation = "Lat: ${position.latitude}, Lng: ${position.longitude}";
        });

        // 👉 Get address info from coordinates
        List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );

        if (placemarks.isNotEmpty) {
          //Placemark place = placemarks[0];
          final place = placemarks.first;

          print("📍 Country: ${place.country}");
          print("📍 State: ${place.administrativeArea}");
          print("📍 District: ${place.subAdministrativeArea}");
          print("📍 Locality / Town / Village: ${place.locality}");
          print("📍 H.no: ${place.name}");
          print("📍 Street: ${place.street}");
          print("📍 SubLocality: ${place.subLocality}");
          print("📍 postalCode: ${place.postalCode}");
          await fetchWeather(position);
          //await sendUserDeviceInfoWithLocation(position);

          // Optional: show in UI
          setState(() {
            _currentLocation =
            "${place.locality}, ${place.subAdministrativeArea}, ${place.administrativeArea}";
          });
        }
      }
    } catch (e) {
      print("❌ Error getting location info: $e");
      setState(() {
        _currentLocation = "Error: $e";
      });
    }
  }


  Future<void> fetchWeather(Position position) async {
    print("🌤️ Fetching weather for location");
    const apiKey = '3d4919ac5ac7bc7a6da3c7b2c5b72533';
    final url =
        'https://api.openweathermap.org/data/2.5/weather?lat=${position.latitude}&lon=${position.longitude}&appid=$apiKey';

    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      weatherData = json.decode(response.body);
      print("✅ Weather data fetched");
      await sendUserDeviceInfoWithLocation(position);
    } else {
      print('❌ Weather API error: ${response.statusCode}');
      weatherData = null;
    }
  }

  Future<void> sendUserDeviceInfoWithLocation(Position position) async {
    if (weatherData == null) {
      print("❌ No weather data available to send");
      return;
    }

    try {
      final battery = Battery();
      int batteryLevel = await battery.batteryLevel;
      BatteryState batteryState = await battery.batteryState;
      bool isCharging = batteryState == BatteryState.charging || batteryState == BatteryState.full;

      final name = weatherData!['name'];
      final tempK = weatherData!['main']['temp'];
      final temp_min  = weatherData!['main']['temp_min'];
      final temp_max  = weatherData!['main']['temp_max'];
      final feelsLikeK = weatherData!['main']['feels_like'];
      final humidity = weatherData!['main']['humidity'];
      final description = weatherData!['weather'][0]['description'];
      final windSpeed = weatherData!['wind']['speed'];
      final tempC = (tempK - 273.15).toStringAsFixed(1);
      final tempMin = (temp_min - 273.15).toStringAsFixed(1);
      final tempMax = (temp_max - 273.15).toStringAsFixed(1);
      final feelsLikeC = (feelsLikeK - 273.15).toStringAsFixed(1);

      // Reverse Geocoding
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      Placemark place = placemarks.first;

      String state = place.administrativeArea ?? 'Unknown';
      String district = place.subAdministrativeArea ?? 'Unknown';
      String village = place.locality ?? place.subLocality ?? 'Unknown';

      // Device Info
      final deviceInfoPlugin = DeviceInfoPlugin();
      String deviceModel = 'Unknown';
      String osVersion = 'Unknown';
      String platform = Platform.operatingSystem;

      if (Platform.isAndroid) {
        AndroidDeviceInfo androidInfo = await deviceInfoPlugin.androidInfo;
        deviceModel = androidInfo.model ?? 'Android';
        osVersion = androidInfo.version.release ?? 'Unknown';
      } else if (Platform.isIOS) {
        IosDeviceInfo iosInfo = await deviceInfoPlugin.iosInfo;
        deviceModel = iosInfo.utsname.machine ?? 'iPhone';
        osVersion = iosInfo.systemVersion ?? 'Unknown';
      }

      // App Info
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      String appVersion = packageInfo.version;

      final url = Uri.parse(
        'https://027in45jb3.execute-api.ap-south-1.amazonaws.com/devs/userDeviceInfo',
      );

      final payload = {
        "userId": "USR_0004",
        "name": "Sameer",
        "phoneNumber": "+91XXXXXXXXXX",
        "language": "Hindi",
        "territory": {
          "state": state,
          "district": district,
          "village": village
        },
        "organization": {
          "partnerOrg": "Local Agri NGO",
          "agentId": "AGT_101"
        },
        "geoLocation": {
          "latitude": position.latitude,
          "longitude": position.longitude,
          "accuracyMeters": position.accuracy,
        },
        "weatherSnapshot": {
          "temperature": tempC,
          "temp_min" : tempMin,
          "temp_max" : tempMax,
          "humidity": humidity,
          "windSpeed": windSpeed,
          "description": description,
          "weatherSource": "device"
        },
        "deviceInfo": {
          "deviceModel": deviceModel,
          "platform": platform,
          "appVersion": appVersion,
          "osVersion": osVersion,
          "batteryLevel": batteryLevel,
          "isCharging": isCharging
        }
      };

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        print("✅ Device info uploaded successfully");
        print("📦 Response: ${response.body}");
      } else {
        print("❌ Upload failed");
        print("⚠️ Status Code: ${response.statusCode}");
        print("⚠️ Body: ${response.body}");
      }
    } catch (e) {
      print("❌ Exception: $e");
    }
  }



  @override
  Widget build(BuildContext context) {
    final userId = ModalRoute.of(context)!.settings.arguments as String?;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.black),
          onPressed: () => Navigator.pushNamed(context, '/profile'),
        ),
        title: const Text(
          'AgriSciense',
          style: TextStyle(
            color: Color(0xFF386641),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildUserInfoCard(userId),
            const SizedBox(height: 30),

            _buildZoneSelectionSection(),

            const SizedBox(height: 30),

            // RECORD VIDEO BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: selectedZone == null ? null : () async {
                  final result = await Navigator.pushNamed(context, '/cameraUIScreen');
                  if (result == true) {
                    setState(() {
                      completedZones.add(selectedZone!);
                      selectedZone = null;
                    });
                  }
                },
                icon: const Icon(Icons.videocam, color: Colors.white),
                label: const Text(
                  'RECORD VIDEO',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC70039),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),

            // const SizedBox(height: 20),
            // _buildInfoCard(
            //   title: 'Sync Status',
            //   children: [
            //     Row(
            //       children: const [
            //         Icon(Icons.cloud_upload, color: Colors.orange),
            //         SizedBox(width: 10),
            //         Text('5 videos pending upload', style: TextStyle(fontSize: 16)),
            //       ],
            //     ),
            //   ],
            // ),
            // const SizedBox(height: 20),
            // _buildInfoCard(
            //   title: 'Latest Alert',
            //   children: [
            //     Row(
            //       children: const [
            //         Icon(Icons.warning, color: Colors.red),
            //         SizedBox(width: 10),
            //         Text('Zone 4 needs attention', style: TextStyle(fontSize: 16)),
            //       ],
            //     ),
            //   ],
            // ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserInfoCard(String? userId) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF386641),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.park, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 15),
            const Text('Agriculture Land', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 15),
          Text('Guard Name $userId', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
          const Text('Zone 3-A', style: TextStyle(color: Colors.white70, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildZoneSelectionSection() {
    return _buildInfoCard(
      title: 'Select Zone',
      children: zones.map((zone) {
        final isCompleted = completedZones.contains(zone);
        return RadioListTile<String>(
          value: zone,
          groupValue: selectedZone,
          onChanged: isCompleted
              ? null
              : (value) {
            setState(() {
              selectedZone = value;
            });
          },
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(zone, style: TextStyle(color: isCompleted ? Colors.grey : Color(0xFF386641))),
              if (isCompleted) const Text("Done ✅", style: TextStyle(color: Colors.green)),
            ],
          ),
          activeColor: Color(0xFF386641),
        );
      }).toList(),
    );
  }

  Widget _buildInfoCard({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 5)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const Divider(height: 25, thickness: 1, color: Colors.grey),
          ...children,
        ],
      ),
    );
  }


}