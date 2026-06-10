// src/features/users/di/user_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_beer_aju/src/core/di/firebase_providers.dart';
import 'package:smart_beer_aju/src/core/logging/logger_provider.dart';
import 'package:smart_beer_aju/src/features/users/data/repositories/user_repository_impl.dart';
import 'package:smart_beer_aju/src/features/users/data/services/user_firestore_service.dart';
import 'package:smart_beer_aju/src/features/users/domain/entities/user_entity.dart';
import 'package:smart_beer_aju/src/features/users/domain/repositories/user_repository.dart';
import 'package:smart_beer_aju/src/features/users/domain/value_objects/user_filter.dart';
import 'package:smart_beer_aju/src/features/users/presentation/providers/user_filter_notifier.dart';
import 'package:smart_beer_aju/src/features/users/presentation/providers/user_notifier.dart';

// ============================================================================
// DATA LAYER - Services
// ============================================================================

/// Provider para o serviço Firestore de usuários
final userFirestoreServiceProvider = Provider<UserFirestoreService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final logger = ref.watch(loggerProvider);
  
  return UserFirestoreService(firestore); // Adicione logger se necessário
});

// ============================================================================
// DATA LAYER - Repositories
// ============================================================================

/// Provider para o repositório de usuários
final userRepositoryProvider = Provider<UserRepository>((ref) {
  final service = ref.watch(userFirestoreServiceProvider);
  final logger = ref.watch(loggerProvider);
  
  return UserRepositoryImpl(service); // Adicione logger se necessário
});

// ============================================================================
// PRESENTATION LAYER - Notifiers (ViewModels)
// ============================================================================

/// Provider para o notifier que gerencia o usuário atual
/// 
/// Este é o principal ViewModel para operações com usuário:
/// - Carregar perfil
/// - Atualizar perfil
/// - Deletar conta
/// - Refresh
final userNotifierProvider = AsyncNotifierProvider<UserNotifier, UserEntity?>(
  UserNotifier.new,
);

/// Provider para o filtro de usuários (lista)
final userFilterProvider = NotifierProvider<UserFilterNotifier, UserFilter>(
  UserFilterNotifier.new,
);

// ============================================================================
// PRESENTATION LAYER - Derived Providers
// ============================================================================

/// Provider que retorna a lista de usuários baseada no filtro atual
///
/// Este provider é automaticamente recalculado quando:
/// - O filtro muda (userFilterProvider)
/// - Qualquer dado relacionado a usuários muda (opcional, via .refresh)
final usersListProvider = FutureProvider<List<UserEntity>>((ref) async {
  final repository = ref.watch(userRepositoryProvider);
  final filter = ref.watch(userFilterProvider);
  final logger = ref.watch(loggerProvider);
  
  logger.info('Loading users list with filter: role=${filter.role}, query=${filter.query}');
  
  final result = await repository.getAll(
    role: filter.role,
    query: filter.query,
  );
  
  return result.fold(
    onSuccess: (users) {
      logger.info('Users loaded: ${users.length} users found');
      return users;
    },
    onFailure: (failure) {
      logger.error('Failed to load users', error: failure.message);
      return <UserEntity>[]; // Retorna lista vazia em caso de erro
    },
  );
});

// ============================================================================
// PRESENTATION LAYER - UI State Providers (Opcionais)
// ============================================================================

/// Provider para acessar o usuário atual diretamente (conveniência)
final currentUserProvider = Provider<UserEntity?>((ref) {
  final userState = ref.watch(userNotifierProvider);
  return userState.hasValue ? userState.value : null; // Retorna null se não tiver valor ou se for erro
});

/// Provider para verificar se o usuário está logado
final isUserLoggedInProvider = Provider<bool>((ref) {
  final userState = ref.watch(userNotifierProvider);
  return userState.hasValue && userState.value != null;
});

/// Provider para acessar o ID do usuário atual (útil para outras queries)
final currentUserIdProvider = Provider<String?>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.id;
});

/// Provider para mensagens de erro do usuário
final userErrorMessageProvider = Provider<String?>((ref) {
  final notifier = ref.watch(userNotifierProvider.notifier);
  return notifier.lastErrorMessage; // Você precisa expor isso no UserNotifier
});

/// Provider para estado de loading de operações do usuário
final userIsUpdatingProvider = Provider<bool>((ref) {
  final notifier = ref.watch(userNotifierProvider.notifier);
  return notifier.isUpdating; // Você precisa expor isso no UserNotifier
});