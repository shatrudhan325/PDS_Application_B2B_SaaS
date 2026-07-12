import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pds_app/features/authentication/services/token_Decoder.dart';

class ProfileController extends GetxController {
  final fullName = "User".obs;
  final username = "".obs;
  final email = "-".obs;
  final mobile = "-".obs;
  final isLoading = true.obs;
  final role = "".obs;

  @override
  void onInit() {
    super.onInit();
    loadUserData();
  }

  Future<void> loadUserData() async {
    isLoading.value = true;

    fullName.value = await TokenDecoder.getFullName() ?? "User";
    username.value = await TokenDecoder.getUserName() ?? "";
    email.value = await TokenDecoder.getEmail() ?? "-";
    mobile.value = await TokenDecoder.getMobile() ?? "-";
    role.value = await TokenDecoder.getRole() ?? "_";

    isLoading.value = false;
  }

  String get initials {
    return fullName.value
        .split(' ')
        .where((e) => e.isNotEmpty)
        .map((e) => e[0])
        .take(2)
        .join()
        .toUpperCase();
  }
}

class ProfileScreen extends StatelessWidget {
  ProfileScreen({super.key});

  final ProfileController controller = Get.put(ProfileController());

  @override
  Widget build(BuildContext context) {
    final width = Get.width;
    final height = Get.height;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Profile"),
        titleTextStyle: TextStyle(fontSize: 20),
        backgroundColor: Color(0xFF1A57D8),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(vertical: height * 0.03),
          child: Column(
            children: [
              Column(
                children: [
                  CircleAvatar(
                    radius: width * 0.13,
                    backgroundColor: Colors.blue.shade100,
                    child: Text(
                      controller.initials,
                      style: TextStyle(
                        fontSize: width * 0.08,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A57D8),
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.015),
                  Text(
                    controller.fullName.value,
                    style: TextStyle(
                      fontSize: width * 0.05,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (controller.username.value.isNotEmpty)
                    Text(
                      controller.role.value,
                      style: TextStyle(
                        fontSize: width * 0.04,
                        color: Colors.grey,
                      ),
                    ),
                ],
              ),

              SizedBox(height: height * 0.04),
              ProfileInfoTile(
                label: "Mobile Number",
                value: controller.mobile.value,
                icon: Icons.phone,
              ),
              ProfileInfoTile(
                label: "Email",
                value: controller.email.value,
                icon: Icons.email,
              ),
              ProfileInfoTile(
                label: "Settings",
                value: "App Preferences",
                icon: Icons.settings,
              ),
              ProfileInfoTile(
                label: "Help Center",
                value: "Support & FAQs",
                icon: Icons.help_center,
              ),
              ProfileInfoTile(
                label: "Log Out",
                value: "Sign out from account",
                icon: Icons.logout,
                isLogout: true,
              ),
            ],
          ),
        );
      }),
    );
  }
}

class ProfileInfoTile extends StatelessWidget {
  const ProfileInfoTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.isLogout = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isLogout;

  @override
  Widget build(BuildContext context) {
    final width = Get.width;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.05,
        vertical: width * 0.01,
      ),
      child: Container(
        padding: EdgeInsets.all(width * 0.03),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F6F9),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isLogout ? Colors.red : Color(0xFF1A57D8),
              size: width * 0.05,
            ),
            SizedBox(width: width * 0.05),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: width * 0.035,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: width * 0.04,
                      fontWeight: FontWeight.w500,
                      color: isLogout ? Colors.red : Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
