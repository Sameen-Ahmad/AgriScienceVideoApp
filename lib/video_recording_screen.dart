import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  runApp(MaterialApp(
    home: CameraUIScreen(),
  ));
}

class CameraUIScreen extends StatefulWidget {
  @override
  _CameraUIScreenState createState() => _CameraUIScreenState();
}

class _CameraUIScreenState extends State<CameraUIScreen> {
  late CameraController _controller;
  late List<CameraDescription> _cameras;
  bool _videoDone = false;
  bool _isInitialized = false;
  bool _isRecording = false;
  XFile? _videoFile;
  int _selectedCameraIndex = 0;
  String? _saveMessage;
  String? _currentLocation;

  // @override
  // void initState() {
  //   super.initState();
  //   initCamera();
  //   _requestPermissions();
  //   _fetchLocation();
  // }


  @override
  void initState() {
    super.initState();
    _requestPermissions().then((_) {
      _fetchLocation();
      initCamera();
    });
  }

  // Future<void> _requestPermissions() async {
  //   await Permission.camera.request();
  //   await Permission.microphone.request();
  //   await Permission.storage.request();
  //   await Permission.locationWhenInUse.request();
  // }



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





  Future<Position?> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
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
      forceAndroidLocationManager: true,
    );
  }

  void _fetchLocation() async {
    print("📍 Fetching location...");

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      print("🔧 Location services enabled: $serviceEnabled");

      if (!serviceEnabled) {
        print("❌ Location services are disabled. Please enable GPS.");
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      print("🛡️ Initial permission: $permission");

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        print("🛡️ Requested permission: $permission");

        if (permission == LocationPermission.denied) {
          print("❌ Location permission denied.");
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print("❌ Location permission permanently denied. Please go to settings.");
        await Geolocator.openAppSettings();
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
        forceAndroidLocationManager: true,
      );



      print("✅ Latitude: ${position.latitude}, Longitude: ${position.longitude}");

      setState(() {
        _currentLocation = "currentLat: ${position.latitude}, currentLng: ${position.longitude}";
      });
    } catch (e) {
      print("❌ Error fetching location: $e");
      setState(() {
        _currentLocation = "Error: $e";
      });
    }
  }

  Future<void> initCamera() async {
    _cameras = await availableCameras();
    _controller = CameraController(_cameras[0], ResolutionPreset.high);
    await _controller.initialize();
    setState(() {
      _isInitialized = true;
    });
  }

  Future<void> _initializeCamera(int cameraIndex) async {
    _controller = CameraController(_cameras[cameraIndex], ResolutionPreset.high);
    await _controller.initialize();
    setState(() {
      _isInitialized = true;
    });
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;

    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _controller.dispose();
    setState(() {
      _isInitialized = false;
    });
    await _initializeCamera(_selectedCameraIndex);
  }

  Future<void> _startRecording() async {
    if (!_controller.value.isInitialized || _controller.value.isRecordingVideo) {
      return;
    }
    try {
      await _controller.startVideoRecording();
      setState(() {
        _isRecording = true;
        _saveMessage = null;
      });
    } on CameraException catch (e) {
      print('Error starting video recording: $e');
      setState(() {
        _isRecording = false;
      });
    }
  }

  Future<void> _stopRecording() async {
    if (!_controller.value.isRecordingVideo) {
      return;
    }
    try {
      _videoFile = await _controller.stopVideoRecording();
      setState(() {
        _isRecording = false;
      });

      if (_videoFile != null) {
        final filePath = _videoFile!.path;
        final file = File(filePath);
        await uploadVideoToS3UsingPresignedUrl(file); // Call Api Function
        final result = await ImageGallerySaverPlus.saveFile(file.path);
        print(result);

        if (result['isSuccess']) {
          setState(() {
            _saveMessage = 'Video saved to gallery!';
          });
        } else {
          setState(() {
            _saveMessage = 'Failed to save video to gallery: ${result['errorMessage']}';
          });
        }
      }
    } on CameraException catch (e) {
      print('Error stopping video recording: $e');
      setState(() {
        _isRecording = false;
      });
    }
  }

  // Future<void> uploadVideoToS3UsingPresignedUrl(File videoFile) async {
  //   final fileName = 'video_${DateTime.now().millisecondsSinceEpoch}.mp4';
  //
  //   final response = await http.post(
  //     Uri.parse('https://ynjp9d475f.execute-api.ap-south-1.amazonaws.com/dev/upload'),
  //     headers: {'Content-Type': 'application/json'},
  //     body: jsonEncode({'fileName': fileName}),
  //   );
  //
  //   final responseData = jsonDecode(response.body);
  //   final uploadUrl = responseData['uploadUrl'];
  //   final fileUrl = responseData['fileUrl'];
  //
  //   final videoBytes = await videoFile.readAsBytes();
  //   final uploadResponse = await http.put(
  //     Uri.parse(uploadUrl),
  //     headers: {'Content-Type': 'video/mp4'},
  //     body: videoBytes,
  //   );
  //
  //   if (uploadResponse.statusCode == 200) {
  //     print('✅ Video uploaded successfully!');
  //     print('🌐 File available at: $fileUrl');
  //   } else {
  //     print('❌ Upload failed: ${uploadResponse.statusCode}');
  //   }
  // }

  Future<void> uploadVideoToS3UsingPresignedUrl(File videoFile) async {
    try {
      print('📤 Inside the upload S3 Function');
      final fileName = 'video_${DateTime.now().millisecondsSinceEpoch}.mp4';

      // Get location
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
        forceAndroidLocationManager: true,
      );
      print("✅ Location: ${position.latitude}, ${position.longitude}");

      // Payload — adjust according to your Lambda's needs
      final Map<String, dynamic> payload = {
        'fileName': fileName,
        'contentType': 'video/mp4', // Helps Lambda sign correctly
        'userId': "user125",
        'videoId': "vid_${DateTime.now().millisecondsSinceEpoch}",
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'geoLocation': {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracyMeters': position.accuracy,
        },
      };

      print('📦 Sending payload to Lambda: $payload');

      // Step 1: Get presigned URL
      final response = await http.post(
        Uri.parse('https://ynjp9d475f.execute-api.ap-south-1.amazonaws.com/dev/upload'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode != 200) {
        print('❌ Failed to get presigned URL: ${response.statusCode}');
        print('🔻 Response: ${response.body}');
        return;
      }

      final responseData = jsonDecode(response.body);
      final uploadUrl = responseData['uploadUrl'];
      final fileUrl = responseData['fileUrl'];
      if (uploadUrl == null) {
        print('❌ No uploadUrl returned from Lambda.');
        return;
      }
      print('✅ Got presigned URL.');

      // Step 2: Upload video to S3
      final videoBytes = await videoFile.readAsBytes();
      final uploadResponse = await http.put(
        Uri.parse(uploadUrl),
        headers: {
          'Content-Type': 'video/mp4', // must match presigned URL
        },
        body: videoBytes,
      );

      if (uploadResponse.statusCode == 200) {
        print('🎉 Video uploaded successfully!');
        print('🌐 File available at: $fileUrl');
      } else {
        print('❌ Upload failed: ${uploadResponse.statusCode}');
        print('🔻 S3 Response: ${uploadResponse.body}');
      }
    } catch (e, st) {
      print('💥 Exception during upload: $e');
      print(st);
    }
  }




  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(Icons.flash_on, color: Colors.white),
        Text("AUTO", style: TextStyle(color: Colors.white)),
        Icon(Icons.crop_3_2, color: Colors.white),
        Icon(Icons.settings, color: Colors.white),
      ],
    );
  }

  Widget buildBottomBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        IconButton(
          icon: Icon(Icons.cameraswitch, color: Colors.white),
          onPressed: _switchCamera,
        ),
        GestureDetector(
          onTap: () {
            _isRecording ? _stopRecording() : _startRecording();
          },
          child: Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: Icon(
              _isRecording ? Icons.stop : Icons.videocam,
              size: 40,
              color: Colors.white,
            ),
          ),
        ),
        Icon(Icons.video_call, color: Colors.white),
      ],
    );
  }

  Widget buildCameraGridOverlay() {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final height = constraints.maxHeight;
      return Stack(
        children: List.generate(2, (i) {
          return Positioned(
            top: (height / 3) * (i + 1),
            left: 0,
            right: 0,
            child: Divider(color: Colors.white38),
          );
        }) +
            List.generate(2, (i) {
              return Positioned(
                left: (width / 3) * (i + 1),
                top: 0,
                bottom: 0,
                child: VerticalDivider(color: Colors.white38),
              );
            }),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () async {
            setState(() {
              _isInitialized = false;
            });
            await _controller.dispose();
            Navigator.pop(context, true);
          },
        ),
        title: Text(
          "Video Recording",
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
      ),
      body: _isInitialized
          ? Stack(
        children: [
          CameraPreview(_controller),
          buildCameraGridOverlay(),
          Positioned(
            top: 40 + kToolbarHeight,
            left: 20,
            right: 20,
            child: buildTopBar(),
          ),
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: buildBottomBar(),
          ),
          if (_saveMessage != null)
            Positioned(
              bottom: 100,
              left: 10,
              right: 10,
              child: Container(
                padding: EdgeInsets.all(8),
                color: Colors.black54,
                child: Text(
                  _saveMessage!,
                  style: TextStyle(color: Colors.white, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          if (_currentLocation != null)
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                color: Colors.black45,
                child: Text(
                  _currentLocation!,
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ),
        ],
      )
          : Center(child: CircularProgressIndicator()),
    );
  }
}
