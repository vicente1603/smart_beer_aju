// features/users/presentation/providers/user_notifier.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_beer_aju/src/core/logging/logger_provider.dart';
import 'package:smart_beer_aju/src/core/logging/logger_service.dart';
import 'package:smart_beer_aju/src/core/result/failure.dart';
import 'package:smart_beer_aju/src/features/auth/di/auth_providers.dart';
import 'package:smart_beer_aju/src/features/users/di/user_providers.dart';
import 'package:smart_beer_aju/src/features/users/domain/entities/user_entity.dart';
import 'package:smart_beer_aju/src/features/users/domain/repositories/user_repository.dart';
import 'package:smart_beer_aju/src/features/users/domain/value_objects/user_filter.dart';

// Provider principal
final userNotifierProvider = AsyncNotifierProvider<UserNotifier, UserEntity?>(
  () => UserNotifier(),
);

// Provider para lista de usuários (separado do usuário atual)
final userListProvider = FutureProvider.family<List<UserEntity>, UserFilter?>(
  (ref, filter) async {
    final repository = ref.read(userRepositoryProvider);
    final logger = ref.read(loggerProvider);
    
    logger.info('Loading users with filter: ${filter?.role}, ${filter?.query}');
    
    final result = await repository.getAll(
      role: filter?.role,
      query: filter?.query,
    );
    
    return result.fold(
      onSuccess: (users) => users,
      onFailure: (failure) {
        logger.error('Failed to load users', error: failure.message);
        return <UserEntity>[];
      },
    );
  },
);

class UserNotifier extends AsyncNotifier<UserEntity?> {
  late final UserRepository _repository;
  late final LoggerService _logger;
  
  // Estado interno para operações específicas
  String? _lastErrorMessage;
  bool _isUpdating = false;
  
  String? get lastErrorMessage => _lastErrorMessage;
  bool get isUpdating => _isUpdating;

  @override
  Future<UserEntity?> build() async {
    // Inicializa dependências
    _repository = ref.read(userRepositoryProvider);
    _logger = ref.read(loggerProvider);
    
    // Escuta mudanças no auth state
    _listenToAuthChanges();
    
    // Carrega usuário inicial se existir
    final authState = ref.read(authNotifierProvider);
    
    if (authState.hasValue && authState.value != null) {
      return await _loadUser(authState.value!.id);
    }
    
    return null;
  }
  
  // MARK: - Private Helpers
  
  void _listenToAuthChanges() {
    ref.listen(authNotifierProvider, (previous, next) {
      next.when(
        data: (firebaseUser) async {
          if (firebaseUser != null) {
            _logger.info('Auth changed: user ${firebaseUser.id} logged in');
            state = const AsyncLoading();
            
            final user = await _loadUser(firebaseUser.id);
            state = AsyncData(user);
          } else {
            _logger.info('Auth changed: user logged out');
            state = const AsyncData(null);
          }
        },
        error: (error, stack) {
          _logger.error('Auth error', error: error, stackTrace: stack);
          state = AsyncError(error, stack);
        },
        loading: () {
          state = const AsyncLoading();
        },
      );
    });
  }
  
  Future<UserEntity?> _loadUser(String uid) async {
    _logger.info('Loading user: $uid');
    _clearError();
    
    final result = await _repository.getById(uid);
    
    return result.fold(
      onSuccess: (user) {
        if (user == null) {
          _logger.warning('User not found: $uid');
        } else {
          _logger.info('User loaded: ${user.id}');
        }
        return user;
      },
      onFailure: (failure) {
        _lastErrorMessage = failure.message;
        _logger.error('Failed to load user', error: failure.message);
        throw failure; // Deixa o AsyncNotifier lidar com o erro
      },
    );
  }
  
  void _clearError() {
    _lastErrorMessage = null;
    ref.invalidate(userLastErrorMessageProvider);
  }
  
  void _setUpdating(bool updating) {
    _isUpdating = updating;
    ref.invalidate(userIsUpdatingProvider);
  }

  // MARK: - Commands (expostos para a View)
  
  /// Command: Atualizar perfil do usuário
  Future<void> updateProfile(UserEntity updatedUser) async {
    _logger.info('Updating user profile: ${updatedUser.id}');
    
    _setUpdating(true);
    _clearError();
    state = const AsyncLoading();
    
    final result = await _repository.update(updatedUser);
    
    await result.foldAsync(
      onSuccess: (_) async {
        _logger.info('User updated successfully: ${updatedUser.id}');
        state = AsyncData(updatedUser);
      },
      onFailure: (failure) async {
        _logger.error('Failed to update user', error: failure.message);
        _lastErrorMessage = failure.message;
        state = AsyncError(failure, StackTrace.current);
      },
    );
    
    _setUpdating(false);
  }
  
  /// Command: Deletar conta do usuário
  Future<void> deleteAccount() async {
    final currentUser = state.value;
    
    if (currentUser == null) {
      _logger.warning('Delete account called with no user');
      return;
    }
    
    _logger.info('Deleting account: ${currentUser.id}');
    
    _setUpdating(true);
    _clearError();
    state = const AsyncLoading();
    
    final result = await _repository.delete(currentUser.id);
    
    result.fold(
      onSuccess: (_) {
        _logger.info('Account deleted successfully: ${currentUser.id}');
        state = const AsyncData(null);
      },
      onFailure: (failure) {
        _logger.error('Failed to delete account', error: failure.message);
        _lastErrorMessage = failure.message;
        state = AsyncError(failure, StackTrace.current);
      },
    );
    
    _setUpdating(false);
  }
  
  /// Command: Recarregar dados do usuário
  Future<void> refresh() async {
    final authState = ref.read(authNotifierProvider);
    
    if (!authState.hasValue || authState.value == null) {
      _logger.warning('Refresh called with no authenticated user');
      return;
    }
    
    _logger.info('Refreshing user data');
    
    _setUpdating(true);
    state = const AsyncLoading();
    
    try {
      final user = await _loadUser(authState.value!.id);
      state = AsyncData(user);
    } catch (error, stack) {
      state = AsyncError(error, stack);
    }
    
    _setUpdating(false);
  }
}

// MARK: - Providers Auxiliares

/// Provider para mensagens de erro
final userLastErrorMessageProvider = Provider<String?>((ref) {
  final notifier = ref.watch(userNotifierProvider.notifier);
  return notifier.lastErrorMessage;
});

/// Provider para estado de loading de operações
final userIsUpdatingProvider = Provider<bool>((ref) {
  final notifier = ref.watch(userNotifierProvider.notifier);
  return notifier.isUpdating;
});

/// Provider para o estado atual do usuário (conveniência)
final currentUserProvider = Provider<UserEntity?>((ref) {
  final userState = ref.watch(userNotifierProvider);
  return userState.hasValue ? userState.value : null;
});