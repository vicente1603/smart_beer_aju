// features/auth/presentation/providers/auth_notifier.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_beer_aju/src/core/logging/logger_provider.dart';
import 'package:smart_beer_aju/src/core/logging/logger_service.dart';
import 'package:smart_beer_aju/src/core/result/failure.dart';
import 'package:smart_beer_aju/src/features/auth/domain/entities/login_entity.dart';
import 'package:smart_beer_aju/src/features/auth/domain/entities/register_entity.dart';
import 'package:smart_beer_aju/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:smart_beer_aju/src/features/auth/di/auth_providers.dart';
import 'package:smart_beer_aju/src/features/users/domain/entities/user_entity.dart';
import 'package:smart_beer_aju/src/features/users/domain/repositories/user_repository.dart';
import 'package:smart_beer_aju/src/features/users/di/user_providers.dart';

// Provider para usar nas Views
final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, UserEntity?>(
  () => AuthNotifier(),
);

class AuthNotifier extends AsyncNotifier<UserEntity?> {
  // Dependências (serão inicializadas no build)
  late final AuthRepository _authRepository;
  late final UserRepository _userRepository;
  late final LoggerService _logger;

  // Estado interno da UI (seguindo a documentação)
  // Estes são campos que a View pode acessar via provider separado
  bool _isLoadingAction = false;
  String? _lastErrorMessage;
  
  // Getters para expor à View quando necessário
  bool get isLoadingAction => _isLoadingAction;
  String? get lastErrorMessage => _lastErrorMessage;

  @override
  Future<UserEntity?> build() async {
    // Inicializa dependências (injeção via Riverpod)
    _authRepository = ref.read(authRepositoryProvider);
    _userRepository = ref.read(userRepositoryProvider);
    _logger = ref.read(loggerProvider);

    // Verifica se já existe usuário logado
    final currentUser = _authRepository.currentUser;
    
    if (currentUser == null) {
      _logger.info('No authenticated user found');
      return null;
    }

    // Recarrega dados do usuário
    await currentUser.reload();

    // Verifica email
    if (!currentUser.emailVerified) {
      _logger.warning('Email not verified for user: ${currentUser.email}');
      await _authRepository.signOut();
      return null;
    }

    // Busca dados completos do usuário no Firestore
    final result = await _userRepository.getById(currentUser.uid);

    return result.fold(
      onSuccess: (user) {
        _logger.info('User loaded: ${user?.email}');
        return user;
      },
      onFailure: (failure) {
        _logger.error('Failed to load user', error: failure);
        // Notifica erro sem mudar o estado principal
        _lastErrorMessage = failure.message;
        return null;
      },
    );
  }

  // MARK: - Commands (expostos para a View)
  
  /// Command: Login do usuário
  Future<void> signIn(LoginEntity entity) async {
    _logger.info('signIn started: ${entity.email}');
    
    // Atualiza estado de loading para UI
    _setActionLoading(true);
    _clearLastError();
    
    // Atualiza o estado principal para loading
    state = const AsyncLoading();

    // Executa login
    final result = await _authRepository.signIn(entity);

    await result.foldAsync(
      onSuccess: (_) async => _handleSignInSuccess(entity),
      onFailure: (failure) async => _handleSignInFailure(failure),
    );
    
    _setActionLoading(false);
  }

  /// Command: Registro de novo usuário
  Future<void> register(RegisterEntity entity) async {
    _logger.info('register started: ${entity.email}');
    
    _setActionLoading(true);
    _clearLastError();
    state = const AsyncLoading();

    final result = await _authRepository.signUp(entity);

    await result.foldAsync(
      onSuccess: (credential) async => _handleRegisterSuccess(entity, credential),
      onFailure: (failure) async => _handleRegisterFailure(failure),
    );
    
    _setActionLoading(false);
  }

  /// Command: Logout
  Future<void> signOut() async {
    _logger.info('signOut started');
    
    _setActionLoading(true);
    state = const AsyncLoading();

    final result = await _authRepository.signOut();

    result.fold(
      onSuccess: (_) {
        _clearUserState();
        state = const AsyncData(null);
        _logger.info('signOut success');
      },
      onFailure: (failure) {
        _logger.warning('signOut failed: ${failure.message}');
        _lastErrorMessage = failure.message;
        state = AsyncError(failure, StackTrace.current);
      },
    );
    
    _setActionLoading(false);
  }

  /// Command: Deletar conta
  Future<void> deleteAccount() async {
    _logger.info('deleteAccount started');
    
    _setActionLoading(true);
    _clearLastError();
    state = const AsyncLoading();

    final result = await _authRepository.deleteAccount();

    result.fold(
      onSuccess: (_) {
        _clearUserState();
        state = const AsyncData(null);
        _logger.info('deleteAccount success');
      },
      onFailure: (failure) {
        _logger.warning('deleteAccount failed: ${failure.message}');
        _lastErrorMessage = failure.message;
        state = AsyncError(failure, StackTrace.current);
      },
    );
    
    _setActionLoading(false);
  }

  /// Command: Enviar verificação de email
  Future<void> sendEmailVerification() async {
    _logger.info('sendEmailVerification started');
    
    _setActionLoading(true);
    _clearLastError();

    final result = await _authRepository.sendEmailVerification();

    result.when(
      onSuccess: (_) {
        _logger.info('sendEmailVerification success');
      },
      onFailure: (failure) {
        _logger.warning('sendEmailVerification failed: ${failure.message}');
        _lastErrorMessage = failure.message;
      },
    );
    
    _setActionLoading(false);
  }

  // MARK: - Private Helpers (lógica interna)
  
  Future<void> _handleSignInSuccess(LoginEntity entity) async {
    try {
      final currentUser = _authRepository.currentUser;
      
      if (currentUser == null) {
        _logger.warning('signIn: currentUser is null');
        state = const AsyncData(null);
        _lastErrorMessage = 'Usuário não encontrado';
        return;
      }

      await currentUser.reload();

      if (!currentUser.emailVerified) {
        await _authRepository.signOut();
        _logger.warning('Email not verified: ${entity.email}');
        _lastErrorMessage = 'Email não verificado. Verifique sua caixa de entrada.';
        state = const AsyncData(null);
        return;
      }

      final userResult = await _userRepository.getById(currentUser.uid);

      userResult.fold(
        onSuccess: (user) {
          state = AsyncData(user);
          _logger.info('signIn success: ${entity.email}');
        },
        onFailure: (failure) {
          _lastErrorMessage = failure.message;
          state = AsyncError(failure, StackTrace.current);
        },
      );
    } catch (err, stack) {
      _logger.error('signIn processing error', error: err, stackTrace: stack);
      _lastErrorMessage = 'Erro ao processar login';
      state = AsyncError(
        UnknownFailure('Erro ao processar login', err),
        stack,
      );
    }
  }

  Future<void> _handleSignInFailure(Failure failure) async {
    _logger.warning('signIn failed: ${failure.message}');
    _lastErrorMessage = failure.message;
    state = AsyncError(failure, StackTrace.current);
  }

  Future<void> _handleRegisterSuccess(
    RegisterEntity entity,
    dynamic credential,
  ) async {
    try {
      final firebaseUser = credential.user;
      
      if (firebaseUser != null) {
        // Cria usuário no Firestore
        final newUser = UserEntity(
          id: firebaseUser.uid,
          email: entity.email,
          name: entity.name,
          role: UserRole.student,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await _userRepository.create(newUser);
        await firebaseUser.sendEmailVerification();
        await _authRepository.signOut();
        
        _logger.info('User created and verification sent: ${entity.email}');
        _clearUserState();
        state = const AsyncData(null);
        
        // Mensagem de sucesso para a UI
        _lastErrorMessage = null; // limpa erro anterior
      } else {
        _logger.warning('register: firebaseUser is null');
        _lastErrorMessage = 'Erro ao criar usuário';
        state = const AsyncData(null);
      }
    } catch (err, stack) {
      _logger.error('register processing error', error: err, stackTrace: stack);
      _lastErrorMessage = 'Erro ao processar cadastro';
      state = AsyncError(
        UnknownFailure('Erro ao processar cadastro', err),
        stack,
      );
    }
  }

  Future<void> _handleRegisterFailure(Failure failure) async {
    _logger.warning('register failed: ${failure.message}');
    _lastErrorMessage = failure.message;
    state = AsyncError(failure, StackTrace.current);
  }

  void _clearUserState() {
    _lastErrorMessage = null;
    _isLoadingAction = false;
  }
  
  void _setActionLoading(bool isLoading) {
    _isLoadingAction = isLoading;
    // Notifica listeners que o estado de loading de ação mudou
    ref.invalidate(isLoadingActionProvider);
  }
  
  void _clearLastError() {
    _lastErrorMessage = null;
    ref.invalidate(lastErrorMessageProvider);
  }
}

// Providers auxiliares para a UI (seguindo a documentação)
final isLoadingActionProvider = Provider<bool>((ref) {
  return ref.watch(authNotifierProvider).maybeWhen(
    loading: () => true,
    orElse: () => false,
  );
});

final lastErrorMessageProvider = Provider<String?>((ref) {
  // Pode ser extraído do estado ou de um provider separado
  final authState = ref.watch(authNotifierProvider);
  return authState.maybeWhen(
    error: (error, _) => error.toString(),
    orElse: () => null,
  );
});