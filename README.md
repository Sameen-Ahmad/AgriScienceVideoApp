# sam_recordingdemo

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

Metadata Structure
When a video is recorded and uploaded, a metadata object is created and sent along with the file. 
The metadata captures useful context such as user identity, location, timestamp, and device information.
Map<String, dynamic> metadata = {
"userId": userId,
"videoFileName": fileName,
"timestamp": DateTime.now().toUtc().toIso8601String(),
"location": {
"latitude": currentPosition.latitude,
"longitude": currentPosition.longitude,
},
"deviceInfo": {
"platform": Platform.operatingSystem,
"model": androidDeviceInfo.model,
},
}
Key	Description
userId	Unique identifier for the logged-in user
videoFileName	Name of the recorded video file
timestamp	UTC timestamp of when the video was recorded
location	GPS coordinates (latitude and longitude)
deviceInfo	Device platform and model name