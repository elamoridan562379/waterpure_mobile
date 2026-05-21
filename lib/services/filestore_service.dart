import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  FirestoreService._();
  static final FirebaseFirestore db = FirebaseFirestore.instance;
  static final FirebaseAuth auth = FirebaseAuth.instance;
  static User? get currentUser => auth.currentUser;
  static String get uid => auth.currentUser?.uid ?? '';

  static Future<void> ensureDefaultData() async {
    await _ensureProducts();
    await _ensureModuleConfiguration();
    await _ensureClientAccounts();
    await _ensureSubscriptionPlans();
    await _ensureDemoUsers();
  }

  static Future<void> _ensureProducts() async {
    final snapshot = await db.collection('products').limit(1).get();
    if (snapshot.docs.isNotEmpty) return;
    final batch = db.batch();
    final products = [
      {'name': 'Purified Water', 'size': '5 Gallon Slim', 'price': 35.0, 'stock': 420, 'threshold': 50, 'status': 'High', 'isAvailable': true, 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()},
      {'name': 'Mineral Water', 'size': '5 Gallon Round', 'price': 40.0, 'stock': 312, 'threshold': 50, 'status': 'High', 'isAvailable': true, 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()},
      {'name': 'Alkaline Water', 'size': '5 Gallon Slim', 'price': 50.0, 'stock': 85, 'threshold': 50, 'status': 'Medium', 'isAvailable': true, 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()},
      {'name': 'Distilled Water', 'size': '1 Gallon', 'price': 25.0, 'stock': 24, 'threshold': 40, 'status': 'Low', 'isAvailable': true, 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()},
      {'name': 'Sealing Caps', 'size': 'Pack of 100', 'price': 120.0, 'stock': 242, 'threshold': 80, 'status': 'High', 'isAvailable': true, 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()},
    ];
    for (final p in products) { batch.set(db.collection('products').doc(), p); }
    await batch.commit();
  }

  static Future<void> _ensureModuleConfiguration() async {
    final ref = db.collection('module_configurations').doc('global');
    final doc = await ref.get();
    if (doc.exists) return;
    await ref.set({
      'deliveryEnabled': true,
      'customerOrderingEnabled': true,
      'cashierSalesEnabled': true,
      'receiptGenerationEnabled': true,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': 'system',
    });
  }

  static Future<void> _ensureClientAccounts() async {
    final snap = await db.collection('client_accounts').limit(1).get();
    if (snap.docs.isNotEmpty) return;
    final clients = [
      {'stationName': 'Blue Springs Station', 'ownerName': 'Alex Martinez', 'email': 'owner@waterpure.com', 'plan': 'Premium', 'status': 'Active', 'createdAt': FieldValue.serverTimestamp()},
      {'stationName': 'Crystal Clear Water', 'ownerName': 'Sarah Lopez', 'email': 'crystal@waterpure.com', 'plan': 'Basic', 'status': 'Active', 'createdAt': FieldValue.serverTimestamp()},
    ];
    for (final c in clients) { await db.collection('client_accounts').add(c); }
  }

  static Future<void> _ensureSubscriptionPlans() async {
    final snap = await db.collection('subscription_plans').limit(1).get();
    if (snap.docs.isNotEmpty) return;
    await db.collection('subscription_plans').doc('basic').set({'name':'Basic Plan','price':499.0,'features':['Up to 2 stations','Standard reporting','Email support'],'isActive':true,'createdAt':FieldValue.serverTimestamp()});
    await db.collection('subscription_plans').doc('premium').set({'name':'Premium Plan','price':999.0,'features':['Unlimited users','Delivery enabled','Advanced analytics','Priority support'],'isActive':true,'popular':true,'createdAt':FieldValue.serverTimestamp()});
    await db.collection('subscriptions').add({'clientName':'Blue Springs Station','plan':'Premium','amount':999.0,'status':'Paid','expiryDate':'Dec 31, 2026','createdAt':FieldValue.serverTimestamp()});
  }

  static Future<void> _ensureDemoUsers() async {
    final snap = await db.collection('users').limit(1).get();
    if (snap.docs.isNotEmpty) return;
    final users = [
      {'name':'Admin User','email':'admin@waterpure.com','role':'superAdmin','stationId':'global','status':'Active'},
      {'name':'Station Owner','email':'owner@waterpure.com','role':'owner','stationId':'blue_springs','status':'Active'},
      {'name':'Cashier User','email':'cashier@waterpure.com','role':'cashier','stationId':'blue_springs','status':'Active'},
    ];
    for (final u in users) { await db.collection('users').add({...u, 'createdAt':FieldValue.serverTimestamp(), 'updatedAt':FieldValue.serverTimestamp()}); }
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>> moduleConfigStream() => db.collection('module_configurations').doc('global').snapshots();
  static Future<void> updateModuleConfig(Map<String, dynamic> data) => db.collection('module_configurations').doc('global').set({...data, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));

  static Stream<QuerySnapshot<Map<String, dynamic>>> productsStream({bool availableOnly=false}) {
    var q = db.collection('products');
    if (availableOnly) return q.where('isAvailable', isEqualTo: true).snapshots();
    return q.snapshots();
  }
  static Future<void> addProduct({required String name, required String size, required double price, required int stock, int threshold = 50}) async {
    await db.collection('products').add({'name':name,'size':size,'price':price,'stock':stock,'threshold':threshold,'status': stock <= threshold ? 'Low' : 'High','isAvailable': true,'createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
  }
  static Future<void> updateProduct(String id, Map<String, dynamic> data) async => db.collection('products').doc(id).set({...data, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  static Future<void> deleteProduct(String id) async => db.collection('products').doc(id).delete();

  static Future<void> createOrUpdateCustomerProfile({required String name, required String email, String phone = '', String address = ''}) async {
    final user = auth.currentUser;
    if (user == null) return;
    await user.updateDisplayName(name);
    await db.collection('users').doc(user.uid).set({'uid':user.uid,'name':name,'email':email,'phone':phone,'address':address,'role':'customer','status':'Active','totalGallons':0,'creditBalance':0.0,'createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }
  static Stream<DocumentSnapshot<Map<String, dynamic>>> currentUserProfileStream() => db.collection('users').doc(uid).snapshots();
  static Future<Map<String, dynamic>> getCurrentUserProfile() async {
    final user = auth.currentUser;
    if (user == null) return {};
    final doc = await db.collection('users').doc(user.uid).get();
    if (doc.exists) return doc.data() ?? {};
    final fallback = {'uid':user.uid,'name':user.displayName ?? 'Customer','email':user.email ?? '','phone':'','address':'','role':'customer','status':'Active','totalGallons':0,'creditBalance':0.0,'createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()};
    await db.collection('users').doc(user.uid).set(fallback, SetOptions(merge: true));
    return fallback;
  }
  static Future<void> updateCustomerProfile({required String name, required String phone, required String address}) async {
    final user = auth.currentUser; if (user == null) return;
    await user.updateDisplayName(name);
    await db.collection('users').doc(user.uid).set({'name':name,'phone':phone,'address':address,'email':user.email,'role':'customer','updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> usersStream() => db.collection('users').snapshots();
  static Future<void> addUserProfile({required String name, required String email, required String role, String stationId=''}) async {
    await db.collection('users').add({'name':name,'email':email,'role':role,'stationId':stationId,'status':'Active','createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
  }
  static Future<void> updateUserProfile(String id, Map<String,dynamic> data) => db.collection('users').doc(id).set({...data,'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
  static Future<void> deleteUserProfile(String id) => db.collection('users').doc(id).delete();

  static Stream<QuerySnapshot<Map<String, dynamic>>> clientsStream() => db.collection('client_accounts').snapshots();
  static Future<void> addClient({required String stationName, required String ownerName, required String email, String plan='Basic'}) async {
    await db.collection('client_accounts').add({'stationName':stationName,'ownerName':ownerName,'email':email,'plan':plan,'status':'Active','createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
  }
  static Future<void> updateClient(String id, Map<String,dynamic> data) => db.collection('client_accounts').doc(id).set({...data,'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
  static Future<void> deleteClient(String id) => db.collection('client_accounts').doc(id).delete();

  static Stream<QuerySnapshot<Map<String, dynamic>>> subscriptionPlansStream() => db.collection('subscription_plans').snapshots();
  static Stream<QuerySnapshot<Map<String, dynamic>>> subscriptionsStream() => db.collection('subscriptions').snapshots();
  static Future<void> addSubscription({required String clientName, required String plan, required double amount, String status='Pending'}) async {
    await db.collection('subscriptions').add({'clientName':clientName,'plan':plan,'amount':amount,'status':status,'expiryDate':'Dec 31, 2026','createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
  }
  static Future<void> updateSubscription(String id, Map<String,dynamic> data) => db.collection('subscriptions').doc(id).set({...data,'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));

  static Stream<QuerySnapshot<Map<String, dynamic>>> ordersStream() => db.collection('orders').snapshots();
  static Stream<QuerySnapshot<Map<String, dynamic>>> myOrdersStream() => db.collection('orders').where('customerId', isEqualTo: uid).snapshots();
  static Future<String> placeOrder({required String productId, required String productName, required String containerSize, required int quantity, required double price, required String orderType, required String address, required double deliveryFee}) async {
    final user = auth.currentUser;
    if (user == null) throw Exception('User is not logged in.');
    final profile = await getCurrentUserProfile();
    final totalAmount = (price * quantity) + deliveryFee;
    final orderRef = db.collection('orders').doc();
    await db.runTransaction((tx) async {
      final productRef = db.collection('products').doc(productId);
      final productSnap = await tx.get(productRef);
      final productData = productSnap.data() as Map<String, dynamic>? ?? {};
      final currentStock = (productData['stock'] as num?)?.toInt() ?? 0;
      if (currentStock < quantity) throw Exception('Not enough stock available.');
      tx.update(productRef, {'stock': currentStock - quantity, 'updatedAt': FieldValue.serverTimestamp()});
      tx.set(orderRef, {'orderNumber':'WP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}','customerId':user.uid,'customerName':profile['name'] ?? user.displayName ?? 'Customer','customerEmail':user.email,'productId':productId,'productName':productName,'containerSize':containerSize,'quantity':quantity,'price':price,'deliveryFee':deliveryFee,'totalAmount':totalAmount,'orderType':orderType,'deliveryAddress':address,'paymentStatus':'unpaid','deliveryStatus':orderType == 'Delivery' ? 'pending' : 'pickup_pending','status':'pending','receiptGenerated':false,'createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
    });
    if (orderType == 'Delivery') {
      await db.collection('deliveries').doc(orderRef.id).set({'orderId':orderRef.id,'customerId':user.uid,'riderName':'Juan Dela Cruz','riderPhone':'+63 917 000 2026','etaMinutes':15,'status':'pending','address':address,'createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
    }
    return orderRef.id;
  }
  static Future<void> recordCashierSale({required String customerName, required String productId, required String productName, required String containerSize, required int quantity, required double price, required String paymentStatus}) async {
    final total = price * quantity;
    final orderRef = db.collection('orders').doc();
    await db.runTransaction((tx) async {
      final productRef = db.collection('products').doc(productId);
      final productSnap = await tx.get(productRef);
      final data = productSnap.data() as Map<String,dynamic>? ?? {};
      final stock = (data['stock'] as num?)?.toInt() ?? 0;
      if (stock < quantity) throw Exception('Not enough stock.');
      tx.update(productRef, {'stock': stock - quantity, 'updatedAt':FieldValue.serverTimestamp()});
      tx.set(orderRef, {'orderNumber':'WP-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}','customerName':customerName,'productId':productId,'productName':productName,'containerSize':containerSize,'quantity':quantity,'price':price,'totalAmount':total,'orderType':'Walk-in','paymentStatus':paymentStatus,'deliveryStatus':'not_applicable','status': paymentStatus == 'paid' ? 'completed' : 'pending','receiptGenerated': false,'createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
    });
    if (paymentStatus == 'paid') {
      await db.collection('payments').add({'orderId':orderRef.id,'orderNumber':'Walk-in','customerName':customerName,'paymentMethod':'Cash','amount':total,'status':'verified','createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
    }
  }
  static Future<void> submitPayment({required String orderId, required String orderNumber, required String paymentMethod, required double amount, String referenceNumber = '', bool proofUploaded = false}) async {
    final user = auth.currentUser;
    final paymentRef = db.collection('payments').doc();
    final orderRef = db.collection('orders').doc(orderId);
    await db.runTransaction((tx) async {
      tx.set(paymentRef, {'paymentId':paymentRef.id,'orderId':orderId,'orderNumber':orderNumber,'customerId':user?.uid,'customerEmail':user?.email,'paymentMethod':paymentMethod,'referenceNumber':referenceNumber,'proofUploaded':proofUploaded,'amount':amount,'status':'pending_verification','createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
      tx.update(orderRef, {'paymentStatus':'pending_verification','paymentMethod':paymentMethod,'paymentReference':referenceNumber,'updatedAt':FieldValue.serverTimestamp()});
    });
  }
  static Future<void> confirmPayment(String orderId, {String method='Cash'}) async {
    await db.collection('orders').doc(orderId).set({'paymentStatus':'paid','status':'completed','updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
    final pays = await db.collection('payments').where('orderId', isEqualTo: orderId).get();
    if (pays.docs.isEmpty) {
      final order = await db.collection('orders').doc(orderId).get(); final data = order.data() ?? {};
      await db.collection('payments').add({'orderId':orderId,'orderNumber':data['orderNumber'],'customerName':data['customerName'],'paymentMethod':method,'amount':data['totalAmount'] ?? 0,'status':'verified','createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
    } else {
      for (final p in pays.docs) { await p.reference.set({'status':'verified','updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true)); }
    }
  }
  static Future<void> generateReceipt(String orderId) async => db.collection('orders').doc(orderId).set({'receiptGenerated':true,'receiptDate':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
  static Future<void> updateDeliveryStatus(String orderId, String status) async {
    await db.collection('orders').doc(orderId).set({'deliveryStatus':status,'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
    await db.collection('deliveries').doc(orderId).set({'status':status,'updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
  }
  static Future<void> confirmArrival(String orderId) async {
    await db.collection('orders').doc(orderId).set({'deliveryStatus':'delivered','status':'completed','updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
    await db.collection('deliveries').doc(orderId).set({'status':'delivered','updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
  }
}
