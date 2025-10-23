import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';

class UsersController extends GetxController {
  final _firestore = FirebaseFirestore.instance;
  final AuthService _auth = Get.find<AuthService>();

  final isLoading = false.obs;
  final error = RxnString();
  final users = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    // Only load if admin
    if (!_auth.isUserAdmin) {
      // navigate away or throw
      error.value = 'Access denied';
      return;
    }
    fetchUsers();
  }

  Future<void> fetchUsers() async {
    try {
      isLoading.value = true;
      error.value = null;
      final snapshot = await _firestore
          .collection('users')
          .orderBy('createdAt', descending: true)
          .get();
      final list = snapshot.docs.map((d) {
        final data = Map<String, dynamic>.from(d.data());
        data['id'] = d.id;
        // convert timestamps if present
        if (data['createdAt'] is Timestamp) {
          data['createdAt'] = (data['createdAt'] as Timestamp).toDate();
        }
        if (data['lastLogin'] is Timestamp) {
          data['lastLogin'] = (data['lastLogin'] as Timestamp).toDate();
        }
        return data;
      }).toList();
      users.assignAll(list);
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }
}
