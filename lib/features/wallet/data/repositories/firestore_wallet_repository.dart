import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/errors/wallet_data_exception.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Repositorio de producción sobre Cloud Firestore.
///
/// Modelo de datos:
/// ```text
/// users/{uid}/transactions/{txId}
///   title:    string
///   category: string
///   amount:   number (positivo)
///   type:     "income" | "expense"
///   date:     Timestamp
/// ```
///
/// El `uid` se obtiene de [uidProvider], que en la aplicación lee el usuario
/// autenticado. El repositorio nunca acepta un `uid` desde la interfaz: la
/// ruta se deriva de la sesión. Las reglas de `firestore.rules` exigen que
/// `request.auth.uid == uid`. La app en modo demo no usa esta clase.
class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({
    required FirebaseFirestore firestore,
    required String Function() uidProvider,
  }) : _firestore = firestore,
       _uidProvider = uidProvider;

  final FirebaseFirestore _firestore;
  final String Function() _uidProvider;

  String get _uid {
    final uid = _uidProvider().trim();
    if (uid.isEmpty) {
      throw const WalletDataException(
        'No hay una sesión activa para leer la billetera.',
      );
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('users').doc(_uid).collection('transactions');

  /// Escucha la colección del usuario, del movimiento más reciente al más
  /// antiguo. Firestore también notifica una colección vacía.
  ///
  /// Sin sesión lanza [WalletDataException] de forma síncrona, antes de crear
  /// el stream.
  @override
  Stream<WalletSummary> watchSummary() {
    return _collection
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => WalletSummary(
            movements: <Movement>[
              for (final document in snapshot.docs)
                MovementMapper.fromFirestore(document.id, document.data()),
            ],
          ),
        );
  }

  /// Si el movimiento no trae id, `doc()` genera uno. El id no se guarda como
  /// campo: el identificador del documento es la fuente de verdad.
  @override
  Future<void> addMovement(Movement movement) async {
    final collection = _collection;
    final document = movement.id.isEmpty
        ? collection.doc()
        : collection.doc(movement.id);
    await document.set(MovementMapper.toFirestore(movement));
  }

  /// Usa `update` y no `set`: si el documento no existe, Firestore responde
  /// `not-found` en lugar de crearlo, y el error se propaga al bloc.
  @override
  Future<void> updateMovement(Movement movement) async {
    final collection = _collection;
    if (movement.id.isEmpty) {
      throw const WalletDataException(
        'No se puede actualizar un movimiento sin identificador.',
      );
    }
    await collection
        .doc(movement.id)
        .update(MovementMapper.toFirestore(movement));
  }

  /// `delete` es idempotente: eliminar un documento inexistente no falla.
  @override
  Future<void> removeMovement(String movementId) async {
    await _collection.doc(movementId).delete();
  }

  /// Elimina en un solo [WriteBatch]: se borran todos los documentos o ninguno.
  @override
  Future<void> clearMovements() async {
    final snapshot = await _collection.get();
    if (snapshot.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final document in snapshot.docs) {
      batch.delete(document.reference);
    }
    await batch.commit();
  }
}
