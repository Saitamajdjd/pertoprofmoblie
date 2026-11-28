import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_bootstrap.dart';


final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseBootstrap.firestore,
);
