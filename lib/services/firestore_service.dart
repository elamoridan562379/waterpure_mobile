
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  FirestoreService._();

  static final FirebaseFirestore db = FirebaseFirestore.instance;
  static final FirebaseAuth auth = FirebaseAuth.instance;

  static User? get currentUser => auth.currentUser;
  static String get uid => auth.currentUser?.uid ?? '';

  static Future<void> ensureDefaultData() async {
    await ensureDefaultProducts();
    await ensureModuleConfiguration();
    await ensureSubscriptionPlans();
  }

  static Future<void> ensureDefaultProducts() async {
    final snapshot = await db.collection('products').limit(1).get();
    if (snapshot.docs.isNotEmpty) return;
    final batch = db.batch();
    final items = [
      {'name':'Purified Water','size':'5 Gallon Slim','price':35.0,'stock':420,'status':'High','isAvailable':true,'createdAt':FieldValue.serverTimestamp()},
      {'name':'Mineral Water','size':'5 Gallon Round','price':40.0,'stock':312,'status':'High','isAvailable':true,'createdAt':FieldValue.serverTimestamp()},
      {'name':'Alkaline Water','size':'5 Gallon Slim','price':50.0,'stock':85,'status':'Medium','isAvailable':true,'createdAt':FieldValue.serverTimestamp()},
      {'name':'Distilled Water','size':'1 Gallon','price':12.0,'stock':156,'status':'Medium','isAvailable':true,'createdAt':FieldValue.serverTimestamp()},
    ];
    for(final item in items){ batch.set(db.collection('products').doc(), item); }
    await batch.commit();
  }

  static Future<void> ensureModuleConfiguration() async {
    await db.collection('module_configurations').doc('global').set({
      'deliveryEnabled': true,
      'customerOrderingEnabled': true,
      'cashierCanRecordSales': true,
      'cashierCanConfirmPayment': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> ensureSubscriptionPlans() async {
    final ref = db.collection('subscription_plans').doc('basic');
    final doc = await ref.get();
    if (!doc.exists) {
      await db.collection('subscription_plans').doc('basic').set({
        'planName':'Basic Plan','price':999.0,'features':['Sales','Stocks','Reports'],'status':'active','createdAt':FieldValue.serverTimestamp(),
      });
      await db.collection('subscription_plans').doc('premium').set({
        'planName':'Premium Plan','price':1999.0,'features':['Sales','Stocks','Reports','Delivery','Advanced Analytics'],'status':'active','createdAt':FieldValue.serverTimestamp(),
      });
    }
  }

  static Future<void> createOrUpdateCustomerProfile({
    required String name,
    required String email,
    String phone = '',
    String address = '',
  }) async {
    final user = auth.currentUser;
    if (user == null) return;
    await db.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'role': 'customer',
      'totalGallons': 0,
      'creditBalance': 0.0,
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<Map<String,dynamic>> getCurrentUserProfile() async {
    final user = auth.currentUser;
    if (user == null) return {};
    final ref = db.collection('users').doc(user.uid);
    final doc = await ref.get();
    if (doc.exists) return doc.data() ?? {};
    final data = {
      'uid': user.uid,
      'name': user.displayName ?? 'Customer',
      'email': user.email ?? '',
      'phone': '',
      'address': '',
      'role': 'customer',
      'status':'active',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await ref.set(data, SetOptions(merge: true));
    return data;
  }

  static Stream<DocumentSnapshot<Map<String,dynamic>>> currentUserProfileStream(){
    return db.collection('users').doc(uid).snapshots();
  }

  static Stream<QuerySnapshot<Map<String,dynamic>>> productsStream(){
    return db.collection('products').where('isAvailable', isEqualTo: true).snapshots();
  }

  static Future<String> upsertProduct({
    String? id,
    required String name,
    required String size,
    required int stock,
    double price = 35,
    bool isAvailable = true,
  }) async {
    final ref = id == null ? db.collection('products').doc() : db.collection('products').doc(id);
    await ref.set({
      'name': name,
      'size': size,
      'stock': stock,
      'price': price,
      'status': stock <= 30 ? 'Low' : stock <= 160 ? 'Medium' : 'High',
      'isAvailable': isAvailable,
      'updatedAt': FieldValue.serverTimestamp(),
      if (id == null) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return ref.id;
  }

  static Future<DocumentReference<Map<String,dynamic>>> _findOrCreateProduct(String name, String size, double price) async {
    final q = await db.collection('products').where('name', isEqualTo: name).limit(1).get();
    if(q.docs.isNotEmpty) return q.docs.first.reference;
    final ref = db.collection('products').doc();
    await ref.set({
      'name': name, 'size': size, 'price': price, 'stock': 999,
      'status':'High', 'isAvailable':true,
      'createdAt':FieldValue.serverTimestamp(), 'updatedAt':FieldValue.serverTimestamp(),
    });
    return ref;
  }

  static Future<String> placeOrderStatic({
    required String productName,
    required String containerSize,
    required int quantity,
    required double price,
    required String orderType,
    required String address,
    required double deliveryFee,
  }) async {
    final user = auth.currentUser;
    final profile = user == null ? <String,dynamic>{} : await getCurrentUserProfile();
    final productRef = await _findOrCreateProduct(productName, containerSize, price);
    final orderRef = db.collection('orders').doc();
    final total = (price * quantity) + deliveryFee;
    await db.runTransaction((tx) async {
      final productSnap = await tx.get(productRef);
      final productData = productSnap.data() ?? {};
      final currentStock = (productData['stock'] as num?)?.toInt() ?? 0;
      if(currentStock >= quantity){
        tx.update(productRef, {'stock': currentStock - quantity, 'updatedAt':FieldValue.serverTimestamp()});
      }
      tx.set(orderRef, {
        'orderNumber':'WP-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}',
        'customerId': user?.uid ?? 'walkin',
        'customerName': profile['name'] ?? user?.displayName ?? 'Customer',
        'customerEmail': user?.email ?? '',
        'productId': productRef.id,
        'productName': productName,
        'containerSize': containerSize,
        'quantity': quantity,
        'price': price,
        'deliveryFee': deliveryFee,
        'totalAmount': total,
        'orderType': orderType,
        'deliveryAddress': address,
        'paymentStatus': 'unpaid',
        'deliveryStatus': orderType == 'Delivery' ? 'pending' : 'pickup_pending',
        'status': 'pending',
        'source': 'customer_mobile',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    if(orderType == 'Delivery'){
      await db.collection('deliveries').doc(orderRef.id).set({
        'orderId': orderRef.id,
        'customerId': user?.uid ?? 'walkin',
        'riderName': 'Juan Dela Cruz',
        'riderPhone': '+63 917 000 2026',
        'etaMinutes': 15,
        'status': 'pending',
        'address': address,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge:true));
    }
    return orderRef.id;
  }

  static Future<String?> _latestUnpaidOrderId() async {
    final user = auth.currentUser;
    if(user == null) return null;
    final q = await db.collection('orders').where('customerId', isEqualTo: user.uid).get();
    if(q.docs.isEmpty) return null;
    final docs = q.docs.where((d){ final s=(d.data()['paymentStatus'] ?? '').toString(); return s != 'paid';}).toList();
    if(docs.isEmpty) return q.docs.first.id;
    docs.sort((a,b)=>b.id.compareTo(a.id));
    return docs.first.id;
  }

  static Future<void> submitCustomerPaymentLatest({
    required String paymentMethod,
    required double amount,
    String referenceNumber = '',
    bool proofUploaded = false,
  }) async {
    final orderId = await _latestUnpaidOrderId();
    if(orderId == null) {
      await db.collection('payments').add({
        'customerId': uid,
        'customerEmail': auth.currentUser?.email ?? '',
        'paymentMethod': paymentMethod,
        'referenceNumber': referenceNumber,
        'proofUploaded': proofUploaded,
        'amount': amount,
        'status':'pending_verification',
        'createdAt':FieldValue.serverTimestamp(),
      });
      return;
    }
    await submitPayment(orderId: orderId, paymentMethod: paymentMethod, amount: amount, referenceNumber: referenceNumber, proofUploaded: proofUploaded);
  }

  static Future<void> submitPayment({
    required String orderId,
    required String paymentMethod,
    required double amount,
    String referenceNumber = '',
    bool proofUploaded = false,
  }) async {
    final user = auth.currentUser;
    final orderRef = db.collection('orders').doc(orderId);
    final orderSnap = await orderRef.get();
    final order = orderSnap.data() ?? {};
    final paymentRef = db.collection('payments').doc();
    await db.runTransaction((tx) async {
      tx.set(paymentRef, {
        'paymentId': paymentRef.id,
        'orderId': orderId,
        'orderNumber': order['orderNumber'] ?? '',
        'customerId': user?.uid ?? order['customerId'] ?? '',
        'customerName': order['customerName'] ?? user?.displayName ?? 'Customer',
        'customerEmail': user?.email ?? order['customerEmail'] ?? '',
        'paymentMethod': paymentMethod,
        'referenceNumber': referenceNumber,
        'proofUploaded': proofUploaded,
        'amount': amount,
        'status': 'pending_verification',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.set(orderRef, {
        'paymentStatus': 'pending_verification',
        'paymentMethod': paymentMethod,
        'paymentReference': referenceNumber,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge:true));
    });
  }

  static Future<String> recordCashierSale({
    required String customerName,
    required String productName,
    required String containerSize,
    required int quantity,
    required double price,
    required double totalAmount,
    required String paymentMethod,
    String notes = '',
  }) async {
    final productRef = await _findOrCreateProduct(productName, containerSize, price);
    final orderRef = db.collection('orders').doc();
    final isPaid = paymentMethod.toLowerCase().contains('cash');
    await db.runTransaction((tx) async {
      final productSnap = await tx.get(productRef);
      final currentStock = ((productSnap.data()?['stock']) as num?)?.toInt() ?? 0;
      if(currentStock >= quantity){ tx.update(productRef, {'stock': currentStock - quantity, 'updatedAt':FieldValue.serverTimestamp()}); }
      tx.set(orderRef, {
        'orderNumber':'TRX-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        'customerId':'walkin',
        'customerName':customerName,
        'productId':productRef.id,
        'productName':productName,
        'containerSize':containerSize,
        'quantity':quantity,
        'price':price,
        'totalAmount':totalAmount,
        'paymentStatus': isPaid ? 'paid' : 'pending_verification',
        'paymentMethod':paymentMethod,
        'deliveryStatus':'not_for_delivery',
        'status': isPaid ? 'completed' : 'pending_payment',
        'source':'cashier_web',
        'notes':notes,
        'createdAt':FieldValue.serverTimestamp(),
        'updatedAt':FieldValue.serverTimestamp(),
      });
    });
    if(isPaid){
      await db.collection('payments').add({
        'orderId':orderRef.id,
        'orderNumber':'',
        'customerName':customerName,
        'paymentMethod':paymentMethod,
        'amount':totalAmount,
        'status':'verified',
        'createdAt':FieldValue.serverTimestamp(),
      });
    }
    return orderRef.id;
  }

  static Future<void> confirmPaymentByDetails({
    required String orderNumber,
    required String customerName,
    required String productName,
    required double amount,
    required String paymentMethod,
    String referenceNumber = '',
  }) async {
    final q = await db.collection('orders').where('orderNumber', isEqualTo: orderNumber.replaceAll('#','')).limit(1).get();
    DocumentReference<Map<String,dynamic>> orderRef;
    if(q.docs.isNotEmpty){
      orderRef = q.docs.first.reference;
    } else {
      orderRef = db.collection('orders').doc();
      await orderRef.set({
        'orderNumber': orderNumber.replaceAll('#',''),
        'customerName': customerName,
        'productName': productName,
        'totalAmount': amount,
        'status':'pending_payment',
        'source':'cashier_confirm_ui',
        'createdAt':FieldValue.serverTimestamp(),
      }, SetOptions(merge:true));
    }
    await db.runTransaction((tx) async {
      tx.set(orderRef, {
        'paymentStatus':'paid',
        'paymentMethod':paymentMethod,
        'paymentReference':referenceNumber,
        'status':'completed',
        'updatedAt':FieldValue.serverTimestamp(),
      }, SetOptions(merge:true));
      final payRef = db.collection('payments').doc();
      tx.set(payRef, {
        'paymentId':payRef.id,
        'orderId':orderRef.id,
        'orderNumber':orderNumber.replaceAll('#',''),
        'customerName':customerName,
        'productName':productName,
        'amount':amount,
        'paymentMethod':paymentMethod,
        'referenceNumber':referenceNumber,
        'status':'verified',
        'verifiedBy':'cashier',
        'createdAt':FieldValue.serverTimestamp(),
      });
    });
  }

  static Future<void> confirmLatestArrival() async {
    final id = await _latestUnpaidOrderId();
    if(id == null) return;
    await db.collection('orders').doc(id).set({
      'deliveryStatus':'delivered',
      'status':'completed',
      'updatedAt':FieldValue.serverTimestamp(),
    }, SetOptions(merge:true));
    await db.collection('deliveries').doc(id).set({'status':'delivered','updatedAt':FieldValue.serverTimestamp()}, SetOptions(merge:true));
  }

  static Future<void> saveClientAccount({required String stationName, required String ownerName, required String plan, required String status}) async {
    await db.collection('client_accounts').doc(stationName.replaceAll(' ','_').toLowerCase()).set({
      'stationName':stationName,'ownerName':ownerName,'plan':plan,'status':status,'updatedAt':FieldValue.serverTimestamp(),
    }, SetOptions(merge:true));
  }

  static Future<void> saveSystemUser({required String name, required String email, required String role, required String station, required String status}) async {
    await db.collection('users').doc(email.replaceAll('@','_').replaceAll('.','_')).set({
      'name':name,'email':email,'role':role.toLowerCase(),'assignedStation':station,'status':status,'updatedAt':FieldValue.serverTimestamp(),
    }, SetOptions(merge:true));
  }

  static Future<void> saveSubscription({required String clientName, required String plan, String status='active'}) async {
    await db.collection('subscriptions').doc(clientName.replaceAll(' ','_').toLowerCase()).set({
      'clientName':clientName,'plan':plan,'status':status,'updatedAt':FieldValue.serverTimestamp(),
    }, SetOptions(merge:true));
  }

  static Future<void> updateModuleConfiguration({required bool deliveryEnabled, String updatedBy='super_admin'}) async {
    await db.collection('module_configurations').doc('global').set({
      'deliveryEnabled':deliveryEnabled,'updatedBy':updatedBy,'updatedAt':FieldValue.serverTimestamp(),
    }, SetOptions(merge:true));
  }
}
