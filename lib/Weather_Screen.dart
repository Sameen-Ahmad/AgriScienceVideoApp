import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class WeatherScreen extends StatefulWidget {
  @override
  _WeatherScreenState createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  Map<String, dynamic>? weatherData;

  @override
  void initState() {
    super.initState();
    fetchWeather();
  }

  Future<void> fetchWeather() async {
    const apiKey = '3d4919ac5ac7bc7a6da3c7b2c5b72533';
    const lat = 28.6707;
    const lon = 77.2765;

    final url =
        'https://api.openweathermap.org/data/2.5/weather?lat=$lat&lon=$lon&appid=$apiKey';

    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      setState(() {
        weatherData = json.decode(response.body);
      });
    } else {
      print('Error: ${response.statusCode}, ${response.body}');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (weatherData == null) {
      return Scaffold(
        appBar: AppBar(title: Text("Weather")),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final name = weatherData!['name'];
    final tempK = weatherData!['main']['temp'];
    final feelsLikeK = weatherData!['main']['feels_like'];
    final humidity = weatherData!['main']['humidity'];
    final description = weatherData!['weather'][0]['description'];
    final windSpeed = weatherData!['wind']['speed'];

    final tempC = (tempK - 273.15).toStringAsFixed(1);
    final feelsLikeC = (feelsLikeK - 273.15).toStringAsFixed(1);

    return Scaffold(
      appBar: AppBar(title: Text("Weather in $name")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🌡 Temp: $tempC°C', style: TextStyle(fontSize: 22)),
            Text('🤒 Feels like: $feelsLikeC°C', style: TextStyle(fontSize: 18)),
            Text('💧 Humidity: $humidity%', style: TextStyle(fontSize: 18)),
            Text('🌬 Wind Speed: ${windSpeed} m/s', style: TextStyle(fontSize: 18)),
            Text('☁️ Condition: ${description.toString().toUpperCase()}',
                style: TextStyle(fontSize: 18)),
          ],
        ),
      ),
    );
  }
}