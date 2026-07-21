// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Video Downloader';

  @override
  String get navBrowser => 'Navegador';

  @override
  String get navDownloads => 'Descargas';

  @override
  String get navVault => 'Bóveda';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageVi => 'Tiếng Việt';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get downloadsEmpty => 'No hay videos descargados';

  @override
  String get downloadsPaused => 'Pausado';

  @override
  String get downloadsCompleted => 'Completado';

  @override
  String get downloadsFailed => 'Fallido';

  @override
  String get actionResume => 'Reanudar';

  @override
  String get actionPause => 'Pausar';

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get actionDelete => 'Eliminar';

  @override
  String get actionCopyLink => 'Copiar enlace';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get vaultPinPrompt => 'Ingrese el PIN';

  @override
  String get vaultSetupPin => 'Configurar nuevo PIN';

  @override
  String get vaultConfirmPin => 'Confirmar PIN';

  @override
  String get vaultWrongPin => 'PIN incorrecto';

  @override
  String get browserSearchHint => 'Ingrese URL o busque...';

  @override
  String get browserAdblockTitle => 'Bloqueador de anuncios';

  @override
  String get browserAdblockDesc => 'Bloquea anuncios y rastreadores';

  @override
  String get clipboardTitle => 'Portapapeles';

  @override
  String get clipboardSub => 'Descargar enlace copiado';

  @override
  String get pauseAll => 'Pausar todo';

  @override
  String get resumeAll => 'Reanudar todo';

  @override
  String queuedTasks(int count) {
    return '$count tareas en cola';
  }

  @override
  String get vaultTitle => 'Bóveda';

  @override
  String get vaultLocked => 'Bloqueado';

  @override
  String get vaultUnlockPrompt => 'Ingrese el PIN para desbloquear';

  @override
  String get browserHome => 'Inicio';

  @override
  String get browserBookmarks => 'Marcadores';

  @override
  String get browserHistory => 'Historial';

  @override
  String get vaultDecrypting => 'Descifrando de forma segura...';

  @override
  String vaultDecryptError(String error) {
    return 'Error de reproducción segura: $error';
  }

  @override
  String get actionDeletePermanently => 'Eliminar permanentemente';

  @override
  String get vaultDeleteConfirmMsg =>
      '¿Seguro que desea eliminar permanentemente este archivo?';

  @override
  String vaultRestoreError(String error) {
    return 'Error de restauración: $error';
  }

  @override
  String get vaultEmpty => 'La bóveda está vacía';

  @override
  String get vaultEmptySub => 'Los videos seguros aparecerán aquí';

  @override
  String get actionRestore => 'Restaurar';
}
