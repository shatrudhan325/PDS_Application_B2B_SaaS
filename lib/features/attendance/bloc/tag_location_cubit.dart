import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'package:pds_app/core/device/device_identity.dart';
import 'package:pds_app/core/network/api_exception.dart';

import '../data/attendance_repository.dart';
import '../models/location_tag_info.dart';

enum TagLoadStatus { loading, ready, failure }

class TagLocationState extends Equatable {
  const TagLocationState({
    this.loadStatus = TagLoadStatus.loading,
    this.info = const LocationTagInfo(),
    this.tagging = false,
    this.notice,
    this.noticeIsError = false,
    this.noticeSeq = 0,
  });

  final TagLoadStatus loadStatus;
  final LocationTagInfo info;
  final bool tagging;

  /// One-shot snackbar message (seq changes so repeats still fire).
  final String? notice;
  final bool noticeIsError;
  final int noticeSeq;

  TagLocationState copyWith({
    TagLoadStatus? loadStatus,
    LocationTagInfo? info,
    bool? tagging,
    String? notice,
    bool? noticeIsError,
    int? noticeSeq,
  }) {
    return TagLocationState(
      loadStatus: loadStatus ?? this.loadStatus,
      info: info ?? this.info,
      tagging: tagging ?? this.tagging,
      notice: notice ?? this.notice,
      noticeIsError: noticeIsError ?? this.noticeIsError,
      noticeSeq: noticeSeq ?? this.noticeSeq,
    );
  }

  @override
  List<Object?> get props =>
      [loadStatus, info, tagging, notice, noticeIsError, noticeSeq];
}

class TagLocationCubit extends Cubit<TagLocationState> {
  TagLocationCubit(this._repository, this._device)
      : super(const TagLocationState()) {
    fetchInfo();
  }

  final AttendanceRepository _repository;
  final DeviceIdentity _device;

  Future<void> fetchInfo() async {
    emit(state.copyWith(loadStatus: TagLoadStatus.loading));
    try {
      final info = await _repository.getLocationTagInfo();
      emit(state.copyWith(loadStatus: TagLoadStatus.ready, info: info));
    } on ApiException {
      emit(state.copyWith(loadStatus: TagLoadStatus.failure));
    }
  }

  Future<void> tagCurrentLocation() async {
    if (state.info.isApproved || state.tagging) return;
    emit(state.copyWith(tagging: true));
    try {
      final pos = await _determinePosition();
      final address = await _reverseGeocode(pos.latitude, pos.longitude);
      final deviceId = await _device.persistentDeviceId() ?? '';

      await _repository.setLocationTag(
        myLatitude: pos.latitude.toStringAsFixed(5),
        myLongitude: pos.longitude.toStringAsFixed(5),
        isMock: pos.isMocked.toString(),
        address: address,
        accuracy: pos.accuracy.toStringAsFixed(2),
        buildNumber: deviceId,
      );

      emit(state.copyWith(
        tagging: false,
        info: state.info.copyWith(
          isTagged: true,
          taggedLatitude: pos.latitude,
          taggedLongitude: pos.longitude,
        ),
        notice: 'Location tagged successfully',
        noticeIsError: false,
        noticeSeq: state.noticeSeq + 1,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(
        tagging: false,
        notice: e.message,
        noticeIsError: true,
        noticeSeq: state.noticeSeq + 1,
      ));
    } catch (e) {
      // Location-services / permission / geocode failures.
      emit(state.copyWith(
        tagging: false,
        notice: e.toString().replaceFirst('Exception: ', ''),
        noticeIsError: true,
        noticeSeq: state.noticeSeq + 1,
      ));
    }
  }

  Future<Position> _determinePosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) throw Exception('Location services are disabled.');
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions denied');
      }
    }
    return Geolocator.getCurrentPosition(
      locationSettings:
          const LocationSettings(accuracy: LocationAccuracy.best),
    );
  }

  Future<String> _reverseGeocode(double lat, double lng) async {
    try {
      final places = await placemarkFromCoordinates(lat, lng);
      if (places.isEmpty) return '';
      final p = places.first;
      return '${p.name}, ${p.street}, ${p.locality}, ${p.postalCode}, '
          '${p.country}';
    } catch (_) {
      return '';
    }
  }
}
