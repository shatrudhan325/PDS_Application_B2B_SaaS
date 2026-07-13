import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
// import 'package:pds_app/Widgets/Attandence/AttandanceView.dart';
import 'package:pds_app/features/attendance/models/attendance_location_data.dart';

class LiveLocationWidgets extends StatefulWidget {
  final void Function(AttendanceLocationData) onLocationUpdate;

  const LiveLocationWidgets({Key? key, required this.onLocationUpdate})
    : super(key: key);

  @override
  State<LiveLocationWidgets> createState() => _LiveLocationWidgetsState();
}

class _LiveLocationWidgetsState extends State<LiveLocationWidgets> {
  bool _loading = true;
  String? _error;
  Position? _position;
  String? _address;
  double _accuracy = 0;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  // ===================== LOCATION LOGIC =====================
  Future<void> _initLocation() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _setError('Location permission denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _setError('Location permission permanently denied');
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );

      final place = placemarks.isNotEmpty ? placemarks.first : null;
      final addr = place == null
          ? 'Unknown address'
          : '${place.street}, ${place.locality}, ${place.country}';

      setState(() {
        _position = pos;
        _address = addr;
        _accuracy = pos.accuracy;
        _loading = false;
      });

      widget.onLocationUpdate(
        AttendanceLocationData(
          latitude: pos.latitude,
          longitude: pos.longitude,
          isMock: pos.isMocked,
          accuracy: pos.accuracy,
          address: addr,
        ),
      );
    } catch (_) {
      _setError('Failed to get location');
    }
  }

  void _setError(String message) {
    setState(() {
      _error = message;
      _loading = false;
    });
  }

  // ===================== UI =====================
  @override
  Widget build(BuildContext context) {
    final w = Get.width;
    final h = Get.height;

    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red, fontSize: w * 0.04),
            ),
            SizedBox(height: h * 0.01),
            ElevatedButton(
              onPressed: _initLocation,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_position == null) {
      return const Center(child: Text('No location data'));
    }

    return Padding(
      padding: EdgeInsets.all(w * 0.04),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// HEADER
          Row(
            children: [
              Icon(Icons.my_location, color: Colors.white, size: w * 0.05),
              SizedBox(width: w * 0.02),
              Text(
                'Your Location',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: w * 0.045,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          SizedBox(height: h * 0.01),

          /// LAT / LNG
          Row(
            children: [
              _infoChip(
                label: 'Latitude',
                value: _position!.latitude.toStringAsFixed(5),
                w: w,
              ),
              SizedBox(width: w * 0.02),
              _infoChip(
                label: 'Longitude',
                value: _position!.longitude.toStringAsFixed(5),
                w: w,
              ),
              SizedBox(width: w * 0.02),
              _infoChip(
                label: 'Accuracy',
                value: _accuracy.toStringAsFixed(1),
                w: w,
              ),
            ],
          ),

          SizedBox(height: h * 0.018),

          /// ADDRESS
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on_outlined,
                size: w * 0.045,
                color: Colors.white70,
              ),
              SizedBox(width: w * 0.02),
              Expanded(
                child: Text(
                  _address ?? '-',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: w * 0.038,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===================== HELPER WIDGET =====================
  Widget _infoChip({
    required String label,
    required String value,
    required double w,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: w * 0.035, vertical: w * 0.025),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(w * 0.03),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.white70, fontSize: w * 0.03),
          ),
          SizedBox(height: w * 0.01),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: w * 0.035,
            ),
          ),
        ],
      ),
    );
  }
}
