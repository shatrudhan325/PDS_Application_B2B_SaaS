
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:syncfusion_flutter_calendar/calendar.dart';
import 'package:pds_app/core/apiConfig/config.dart';
import '../../../core/Services/token_store.dart';

// ===================== DATA MODEL =====================

enum RecordStatus {
  present,
  absent,
  late,
  leave,
  weekOff,
}

class AttendanceHistoryRecord {
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final DateTime date;
  final String location;
  final RecordStatus status;
  final String totalHours;

  AttendanceHistoryRecord({
    this.checkInTime,
    this.checkOutTime,
    required this.date,
    required this.location,
    required this.status,
    required this.totalHours,
  });

  factory AttendanceHistoryRecord.fromJson(Map<String, dynamic> json) {
    final DateTime parsedDate = DateTime.parse(json['date']);

    final DateTime? checkIn = json['checkInTime'] != null
        ? DateTime.parse(json['checkInTime'])
        : null;

    final DateTime? checkOut = json['checkOutTime'] != null
        ? DateTime.parse(json['checkOutTime'])
        : null;

    String durationStr = "Incomplete";
    if (checkIn != null && checkOut != null) {
      final diff = checkOut.difference(checkIn);
      durationStr = "${diff.inHours}h ${diff.inMinutes % 60}m";
    }

    final statusStr =
    (json['attendanceStatus'] ?? '').toString().toUpperCase();

    late RecordStatus status;
    switch (statusStr) {
      case 'PRESENT':
        status = RecordStatus.present;
        break;
      case 'ABSENT':
        status = RecordStatus.absent;
        break;
      case 'LATE':
        status = RecordStatus.late;
        break;
      case 'LEAVE':
        status = RecordStatus.leave;
        break;
      case 'WEEK_OFF':
        status = RecordStatus.weekOff;
        break;
      default:
        status = RecordStatus.absent;
    }

    return AttendanceHistoryRecord(
      date: parsedDate,
      checkInTime: checkIn,
      checkOutTime: checkOut,
      location: json['locationType'] ?? "Remote",
      status: status,
      totalHours: durationStr,
    );
  }
}

// ===================== API SERVICE =====================

class AttendanceApiService {
  static Future<List<AttendanceHistoryRecord>> fetchRecords({
    int? month,
    int? year,
  }) async {
    final token = await TokenStorage.getToken();

    final queryParams = {
      if (month != null) 'month': month.toString(),
      if (year != null) 'year': year.toString(),
    };

    final uri = Uri.parse(
        '${ApiConfig.baseUrl}/attendance/bymonth'
    ).replace(queryParameters: queryParams);

    debugPrint('URI: $uri');

    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      try {
        final decoded = json.decode(response.body);

        if (decoded is List) {
          return decoded
              .map<AttendanceHistoryRecord>(
                (e) => AttendanceHistoryRecord.fromJson(
                e as Map<String, dynamic>),
          )
              .toList();
        }

        if (decoded is Map<String, dynamic>) {
          return [AttendanceHistoryRecord.fromJson(decoded)];
        }

        throw Exception("Unexpected response format");
      } catch (e, stack) {
        debugPrint(" Attendance parsing error: $e");
        debugPrint(stack.toString());
        rethrow;
      }
    } else {
      debugPrint(
          " API Error ${response.statusCode}: ${response.body}");
      throw Exception("Failed to load attendance");
    }
  }
}

// ===================== UI SCREEN =====================

class PastRecordsScreen extends StatefulWidget {
  const PastRecordsScreen({super.key});

  @override
  State<PastRecordsScreen> createState() => _PastRecordsScreenState();
}

class _PastRecordsScreenState extends State<PastRecordsScreen> {
  bool _isLoading = true;

  Map<DateTime, List<AttendanceHistoryRecord>> _calendarData = {};

  final DateTime _today = DateTime.now();
  late final DateTime _firstAllowedDay;

  DateTime? _selectedDay;
  List<AttendanceHistoryRecord> _selectedRecords = [];

  @override
  void initState() {
    super.initState();
    // _firstAllowedDay =
    //     DateTime(_today.year, _today.month - 2, _today.day);
    _firstAllowedDay = DateTime(
      _today.year,
      _today.month,
      1,
    ).subtract(const Duration(days: 31));

    _loadData();
  }

  // Future<void> _loadData() async {
  //
  //   setState(() => _isLoading = true);
  //   try {
  //
  //     final records = await AttendanceApiService.fetchRecords( month: _today.month,
  //       year: _today.year,);
  //
  //
  //     final filteredRecords = records.where((r) {
  //       final after = r.date.isAfter(_firstAllowedDay) ||
  //           _isSameDay(r.date, _firstAllowedDay);
  //       final before =
  //           r.date.isBefore(_today) || _isSameDay(r.date, _today);
  //       return after && before;
  //     }).toList();
  //
  //     _calendarData.clear();
  //     for (var record in filteredRecords) {
  //       final key =
  //       DateTime(record.date.year, record.date.month, record.date.day);
  //       _calendarData.putIfAbsent(key, () => []);
  //       _calendarData[key]!.add(record);
  //     }
  //
  //     setState(() => _isLoading = false);
  //   } catch (_) {
  //     setState(() => _isLoading = false);
  //   }
  // }
  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final now = DateTime.now();
      final prevMonth = DateTime(now.year, now.month - 1);

      final currentMonthFuture = AttendanceApiService.fetchRecords(
        month: now.month,
        year: now.year,
      );

      final previousMonthFuture = AttendanceApiService.fetchRecords(
        month: prevMonth.month,
        year: prevMonth.year,
      );

      final results = await Future.wait([
        currentMonthFuture,
        previousMonthFuture,
      ]);

      // final allRecords = [...results[0], ...results[1]];
      final allRecords = [...results[0], ...results[1]]
          .where((r) =>
      r.date.isBefore(_today) || _isSameDay(r.date, _today))
          .toList();


      _calendarData.clear();
      for (var record in allRecords) {
        final key = DateTime(
          record.date.year,
          record.date.month,
          record.date.day,
        );
        _calendarData.putIfAbsent(key, () => []);
        _calendarData[key]!.add(record);
      }

      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint("Load error: $e");
      setState(() => _isLoading = false);
    }
  }

  // ===================== DAY COLOR & STATUS =====================

  Color? _getDayCellColor(DateTime date) {
    final key = DateTime(date.year, date.month, date.day);
    final records = _calendarData[key];

    if (date.weekday == DateTime.sunday
       // || date.weekday == DateTime.sunday2
    )
    {
      return const Color(0xFFBDBDBD);
    }

    if (records == null || records.isEmpty) return null;

    switch (records.first.status) {
      case RecordStatus.present:
        return const Color(0xFFE9F7EF);
      case RecordStatus.absent:
        return const Color(0xFFFDECEC);
      case RecordStatus.late:
        return const Color(0xFFFFF8E1);
      case RecordStatus.leave:
        return const Color(0xFFEAF4FF);
      case RecordStatus.weekOff:
        return const Color(0xFFF9FAFB);
    }
  }

  String _getDayStatusText(DateTime date) {
    final key = DateTime(date.year, date.month, date.day);
    final records = _calendarData[key];

    if (records == null || records.isEmpty) return "";
    return _getStatusText(records.first);
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatDate(DateTime d) => "${d.day}/${d.month}/${d.year}";

  String _formatTime(DateTime? d) =>
      d == null ? "—" : "${d.hour}:${d.minute.toString().padLeft(2, '0')}";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text("Attendance History"),
        titleTextStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Colors.white),
        backgroundColor: const Color(0xFF1A57D8),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          _buildCalendar(),
          Expanded(child: _buildSelectedDayRecords()),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    return Container(
      margin: const EdgeInsets.all(10),
      height: 480,
      width: 480,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
      ),
      child: SfCalendar(
        view: CalendarView.month,
        minDate: _firstAllowedDay,
        maxDate: _today,
        monthViewSettings: const MonthViewSettings(
          showTrailingAndLeadingDates: false,
          appointmentDisplayMode: MonthAppointmentDisplayMode.none,
        ),
        monthCellBuilder: (context, MonthCellDetails details) {
          final bgColor = _getDayCellColor(details.date);
          final isToday = _isToday(details.date);
          final statusText = _getDayStatusText(details.date);

          return Container(
            margin: const EdgeInsets.all(5),
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
              border: isToday
                  ? Border.all(color: Colors.blue, width: 2)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  details.date.day.toString(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isToday ? Colors.blue : Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                if (statusText.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusText == "Present"
                          ? Colors.green.shade600
                          : Colors.red.shade600,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusText,
                      style: const TextStyle(
                        fontSize: 6,
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        onTap: (details) {
          if (details.date != null &&
              details.targetElement ==
                  CalendarElement.calendarCell) {
            final key = DateTime(details.date!.year,
                details.date!.month, details.date!.day);
            setState(() {
              _selectedDay = details.date;
              _selectedRecords = _calendarData[key] ?? [];
            });
          }
        },
      ),
    );
  }

  Widget _buildSelectedDayRecords() {
    if (_selectedDay == null) {
      return const Center(child: Text("Select a date"));
    }
    if (_selectedRecords.isEmpty) {
      return const Center(child: Text("No attendance for this day"));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _selectedRecords.length,
      itemBuilder: (context, index) =>
          _buildEnhancedRecordCard(_selectedRecords[index]),
    );
  }

  Widget _buildEnhancedRecordCard(AttendanceHistoryRecord r) {
    final statusText = _getStatusText(r);
    final statusColor = _getStatusColor(r);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 110,
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDate(r.date),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      _buildStatusChip(statusText, statusColor),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.login, size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(_formatTime(r.checkInTime)),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.arrow_forward, size: 16),
                      ),
                      const Icon(Icons.logout, size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(_formatTime(r.checkOutTime)),
                      const Spacer(),
                      Text(
                        r.totalHours,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(r.location),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusText(AttendanceHistoryRecord r) {
    switch (r.status) {
      case RecordStatus.present:
        return "Present";
      case RecordStatus.absent:
        return "Absent";
      case RecordStatus.late:
        return "Late";
      case RecordStatus.leave:
        return "Leave";
      case RecordStatus.weekOff:
        return "Week Off";
    }
  }

  Color _getStatusColor(AttendanceHistoryRecord r) {
    switch (r.status) {
      case RecordStatus.present:
        return Colors.green;
      case RecordStatus.absent:
        return Colors.red;
      case RecordStatus.late:
        return Colors.orange;
      case RecordStatus.leave:
        return Colors.blue;
      case RecordStatus.weekOff:
        return Colors.grey;
    }
  }

  Widget _buildStatusChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
