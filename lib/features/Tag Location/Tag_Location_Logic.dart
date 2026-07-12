import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:pds_app/core/Services/Android_id_get.dart';
import 'package:pds_app/core/apiConfig/config.dart';
import 'package:pds_app/core/Services/token_store.dart';

// (Keep your existing data models and services exactly as they are)
const String _setLocationTagUrl =
    '${ApiConfig.baseUrl}/attendance/setlocationtag';
const String _getLocationTagUrl =
    '${ApiConfig.baseUrl}/attendance/getlocationtaginfo';

class AttendanceLocationData {
  final double latitude;
  final double longitude;
  final double accuracy;
  final bool isMock;
  final String address;
  AttendanceLocationData({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.isMock,
    required this.address,
  });
}

class LocationService {
  final String apiUrl;
  LocationService({this.apiUrl = _setLocationTagUrl});
  Future<bool> sendLocationTag({
    required String myLatitude,
    required String myLongitude,
    required String isMock,
    required String address,
    required String accuracy,
    required String buildNumber,
    String type = '',
  }) async {
    final String? authToken = await TokenStorage.getToken();
    final Map<String, dynamic> data = {
      'myLatitude': myLatitude,
      'myLongitude': myLongitude,
      'isMock': isMock,
      'address': address,
      'accuracy': accuracy,
      'buildNumber': buildNumber,
      'type': type,
    };
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: <String, String>{
          'Content-Type': 'application/json',
          if (authToken != null) 'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode(data),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }
}

class TagLocationPage extends StatefulWidget {
  const TagLocationPage({Key? key}) : super(key: key);
  @override
  State<TagLocationPage> createState() => _TagLocationPageState();
}

class _TagLocationPageState extends State<TagLocationPage> {
  final LocationService _locationService = LocationService();
  double? targetLatitude;
  double? targetLongitude;
  bool userTagged = false;
  bool approved = false;
  bool _isTagging = false;
  late Future<void> _initialFetchFuture;

  @override
  void initState() {
    super.initState();
    _initialFetchFuture = fetchTagInfo();
  }

  // (Keep all your existing logic methods: _determinePosition, _reverseGeocode, fetchTagInfo, _tagLocation)
  Future<Position> _determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) throw Exception('Location services are disabled.');
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied)
        throw Exception('Location permissions denied');
    }
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.best,
    );
  }

  Future<String> _reverseGeocode(double lat, double lng) async {
    try {
      final List<Placemark> places = await placemarkFromCoordinates(lat, lng);
      if (places.isEmpty) return '';
      final p = places.first;
      return "${p.name}, ${p.street}, ${p.locality}, ${p.postalCode}, ${p.country}";
    } catch (e) {
      return '';
    }
  }

  Future<void> fetchTagInfo() async {
    final String? authToken = await TokenStorage.getToken();
    try {
      final response = await http.get(
        Uri.parse(_getLocationTagUrl),
        headers: {
          'Content-Type': 'application/json',
          if (authToken != null) 'Authorization': 'Bearer $authToken',
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          targetLatitude = (data["taggedLatitude"] as num?)?.toDouble();
          targetLongitude = (data["taggedLongitude"] as num?)?.toDouble();
          approved = data["approved"] ?? false;
          userTagged = data["tagged"] ?? false;
        });
      } else {
        throw Exception('Server returned ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _tagLocation() async {
    if (approved) return;
    setState(() => _isTagging = true);
    try {
      final Position pos = await _determinePosition();
      final address = await _reverseGeocode(pos.latitude, pos.longitude);
      //final osBuildNumber =
        //  await AndroidOsBuildNumberService.getOsBuildNumber() ?? '';
      final deviceId =
          await PersistentDeviceIdService.getPersistentDeviceId() ?? '';

      final bool success = await _locationService.sendLocationTag(
        myLatitude: pos.latitude.toStringAsFixed(5),
        myLongitude: pos.longitude.toStringAsFixed(5),
        isMock: pos.isMocked.toString(),
        address: address,
        accuracy: pos.accuracy.toStringAsFixed(2),
        buildNumber: deviceId,
      );
      if (success) {
        setState(() {
          userTagged = true;
          targetLatitude = pos.latitude;
          targetLongitude = pos.longitude;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location tagged successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isTagging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialFetchFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FD),
          appBar: AppBar(
            title: const Text(
              'Location Tagging',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 20,
                color: Colors.white,
              ),
            ),
            centerTitle: true,
            backgroundColor: const Color(0xFF1A57D8),
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: () =>
                    setState(() => _initialFetchFuture = fetchTagInfo()),
              ),
            ],
          ),
          body: Column(
            children: [
              // Blue Header Background
              Container(
                height: 35,
                decoration: const BoxDecoration(
                  color: Color(0xFF1A57D8),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(24),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      // Main Status Card
                      _buildInfoCard(),
                      const SizedBox(height: 40),
                      // Action Button
                      _buildActionButton(),
                      const SizedBox(height: 20),
                      // Bottom Status Message
                      _buildStatusFooter(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 5,
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1A57D8).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.business_rounded,
              size: 40,
              color: Color(0xFF1A57D8),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Assigned Office Location',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2D3142),
            ),
          ),
          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 20),
          _buildDataRow(
            Icons.explore_outlined,
            'Latitude',
            targetLatitude?.toStringAsFixed(5) ?? "Not Set",
          ),
          _buildDataRow(
            Icons.explore_outlined,
            'Longitude',
            targetLongitude?.toStringAsFixed(5) ?? "Not Set",
          ),
          _buildDataRow(
            userTagged
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked,
            'Tagged Status',
            userTagged ? 'True' : 'False',
            valueColor: userTagged ? Colors.green : Colors.orange,
          ),
          _buildDataRow(
            approved
                ? Icons.verified_user_rounded
                : Icons.pending_actions_rounded,
            'Approval Status',
            approved ? 'Approved' : 'Awaiting Approval',
            valueColor: approved ? Colors.green : Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildDataRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: valueColor ?? const Color(0xFF2D3142),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isTagging ? null : _tagLocation,
        style: ElevatedButton.styleFrom(
          backgroundColor: approved ? Colors.grey : const Color(0xFF1A57D8),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 2,
        ),
        child: _isTagging
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              )
            : Text(
                approved ? 'ALREADY VERIFIED' : 'TAG CURRENT LOCATION',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
      ),
    );
  }

  Widget _buildStatusFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        color: userTagged
            ? Colors.green.withOpacity(0.1)
            : Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        userTagged
            ? 'Location tagging is completed.'
            : 'Please stand at your office to tag location.',
        style: TextStyle(
          color: userTagged ? Colors.green[700] : Colors.orange[800],
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
