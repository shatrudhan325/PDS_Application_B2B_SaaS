
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pds_app/core/Services/token_store.dart';
import 'package:pds_app/core/apiConfig/config.dart';

// 1. DATA MODEL
class Leave {
  final String employeeName;
  final DateTime fromDate;
  // final DateTime toDate;
  final String leaveType;
  final String reason;
  final String status;
  final bool approved;
  final String? approvedBy;
  final DateTime? approvedOn;

  Leave({
    required this.employeeName,
    required this.fromDate,
    // required this.toDate,
    required this.leaveType,
    required this.reason,
    required this.status,
    required this.approved,
    this.approvedBy,
    this.approvedOn,
  });

  factory Leave.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(String? s) =>
        s == null ? DateTime.now() : (DateTime.tryParse(s) ?? DateTime.now());

    return Leave(
      employeeName: (json['name'] as String?) ?? 'Unknown Employee',
      fromDate: parseDate(json['startDate'] as String?),
      // toDate: parseDate(json['endDate'] as String?),
      leaveType: (json['leaveRequestType'] as String?) ?? 'GENERAL',
      reason: (json['reason'] as String?) ?? 'No reason provided',
      status:
          (json['leaveStatus'] as String? ??
                  (json['approved'] == true ? 'APPROVED' : 'PENDING'))
              .toUpperCase(),
      approved: json['approved'] ?? false,
      approvedBy: json['approvedBy'] as String?,
      approvedOn: json['approvedOn'] != null
          ? DateTime.tryParse(json['approvedOn'])
          : null,
    );
  }
}

// 2. GETX CONTROLLER (Logic & Performance)
class LeaveController extends GetxController {
  var leaves = <Leave>[].obs;
  var isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchLeaves();
  }

  Future<void> fetchLeaves() async {
    try {
      isLoading(true);
      final url = Uri.parse('${ApiConfig.baseUrl}/leave/get_leaves');
      final String? authToken = await TokenStorage.getToken();

      final response = await http.get(
        url,
        headers: {
          'Accept': 'application/json',
          if (authToken != null) 'Authorization': 'Bearer $authToken',
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        List<dynamic> list = (decoded is Map)
            ? (decoded['data'] ?? [decoded])
            : decoded;
        // Background mapping to keep UI smooth
        leaves.assignAll(list.map((e) => Leave.fromJson(e)).toList());
      }
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to sync data",
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading(false);
    }
  }

  Map<String, dynamic> getStatusStyle(String status) {
    if (status.contains('APPROVE')) {
      return {
        'text': 'Approved',
        'color': Colors.green,
        'icon': Icons.check_circle,
      };
    }
    if (status.contains('REJECT') || status.contains('DENY')) {
      return {'text': 'Rejected', 'color': Colors.red, 'icon': Icons.cancel};
    }
    return {
      'text': 'Pending',
      'color': Colors.orange,
      'icon': Icons.pending_actions,
    };
  }
}

// 3. RESPONSIVE SCREEN
class MyLeavesScreen extends StatelessWidget {
  const MyLeavesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(LeaveController());
    final DateFormat df = DateFormat('MMM dd, yyyy');

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6F9),
      appBar: AppBar(
        title: const Text("Leave Status"),
        titleTextStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 18,
          color: Colors.white,
        ),
        backgroundColor: const Color(0xFF1A57D8),
        centerTitle: true,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }
        if (controller.leaves.isEmpty) {
          return const Center(child: Text("No detailed records found"));
        }

        return RefreshIndicator(
          onRefresh: controller.fetchLeaves,
          child: context.responsiveValue(
            mobile: _buildListView(controller, df),
            tablet: _buildGridView(controller, df, 2),
            desktop: _buildGridView(controller, df, 3),
          )!,
        );
      }),
    );
  }

  Widget _buildListView(LeaveController controller, DateFormat df) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: controller.leaves.length,
      itemBuilder: (context, i) =>
          _detailedLeaveCard(controller.leaves[i], df, controller),
    );
  }

  Widget _buildGridView(
    LeaveController controller,
    DateFormat df,
    int crossCount,
  ) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 220,
      ),
      itemCount: controller.leaves.length,
      itemBuilder: (context, i) =>
          _detailedLeaveCard(controller.leaves[i], df, controller),
    );
  }

  // 4. IMPROVED DETAILED CARD
  Widget _detailedLeaveCard(
    Leave leave,
    DateFormat df,
    LeaveController controller,
  ) {
    final style = controller.getStatusStyle(leave.status);
    final Color statusColor = Color(0xFF1A57D8);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // 1. Color Indicator
              Container(width: 6, color: statusColor),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 2. Header: Name & Status Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              leave.employeeName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFF2D3142),
                              ),
                            ),
                          ),
                          _statusBadge(
                            style['text'],
                            statusColor,
                            style['icon'],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // 3. Middle Section: Date and Type
                      Row(
                        children: [
                          const Icon(
                            Icons.date_range,
                            size: 16,
                            color: Colors.blueGrey,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "${df.format(leave.fromDate)}",
                            //  - ${df.format(leave.toDate)}",
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              leave.leaveType.replaceAll('_', ' '),
                              style: const TextStyle(
                                color: Color(0xFF1A57D8),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24, thickness: 0.5),

                      // 4. Details Section: Reason
                      Text(
                        "REASON",
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        leave.reason,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),

                      // 5. Footer Section: Approved By (Conditional)
                      if (leave.status == 'APPROVED' &&
                          leave.approvedBy != null) ...[
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_user,
                                size: 14,
                                color: Colors.green,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "Approved By: ${leave.approvedBy!.split('@')[0].toUpperCase()}",
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
