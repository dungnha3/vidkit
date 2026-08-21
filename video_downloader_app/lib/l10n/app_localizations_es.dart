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

  @override
  String get onboardingNext => 'Tiếp tục';

  @override
  String get onboardingSkip => 'Bỏ qua';

  @override
  String get onboardingTermsAgree => 'Tôi đồng ý với ';

  @override
  String get onboardingTerms => 'Điều khoản dịch vụ';

  @override
  String get onboardingPrivacy => 'Chính sách bảo mật';

  @override
  String get onboardingAgreePrompt =>
      'Vui lòng đồng ý với Điều khoản Dịch vụ để tiếp tục';

  @override
  String get onboardingStartTrial => 'Dùng thử Pro 3 ngày miễn phí';

  @override
  String get onboardingContinueFree => 'Tiếp tục với bản Free';

  @override
  String get onboardingTrialActive =>
      '🎉 Đã kích hoạt 3 ngày dùng thử Pro! Tận hưởng trọn vẹn mọi tính năng cao cấp.';

  @override
  String get onboardingFreeVsProTitle => 'Chọn gói dịch vụ của bạn';

  @override
  String get onboardingFeatureNoAds => 'Không quảng cáo';

  @override
  String get onboardingFeature4K => 'Tải video 4K/HD';

  @override
  String get onboardingFeatureVault => 'Thư mục bảo mật';

  @override
  String get onboardingFeatureTabs => 'Số Tab không giới hạn';

  @override
  String get onboardingFeatureFree => 'Bản Free';

  @override
  String get onboardingFeaturePro => 'Bản Pro';

  @override
  String get onboardingFeatureAdUnlock => 'Xem QC mở 24h';

  @override
  String get onboardingFeatureUnlimited => 'Không giới hạn';

  @override
  String get onboardingFeatureLimit3 => 'Tối đa 3 tab';

  @override
  String get onboardingFeatureStandard => 'Chất lượng thường';

  @override
  String get slide1Title => 'Duyệt web thông minh';

  @override
  String get slide1Desc =>
      'Tìm kiếm và lướt các trang web yêu thích với trình duyệt tích hợp an toàn.';

  @override
  String get slide2Title => 'Tự động bắt link video';

  @override
  String get slide2Desc =>
      'Chỉ cần phát video, ứng dụng sẽ tự động dò tìm liên kết tải xuống lập tức.';

  @override
  String get slide3Title => 'Tải chất lượng cao & Bảo mật';

  @override
  String get slide3Desc =>
      'Tự chọn chất lượng tải xuống và lưu trữ mã hóa riêng tư trong Thư mục bảo mật.';

  @override
  String get splashSubtitle => 'NAVEGAR · GUARDAR · ORGANIZAR';

  @override
  String get tabSuspendedTitle => 'Pestaña en pausa para ahorrar memoria';

  @override
  String get tabSuspendedDesc => 'Toca para recargar la página automáticamente';

  @override
  String get tabReloadAction => 'Recargar la página';

  @override
  String get feedbackTitle => 'Comentarios';

  @override
  String get feedbackSuccess =>
      '¡Gracias por tus comentarios! Revisaremos y mejoraremos lo antes posible.';

  @override
  String get downloadsProTip =>
      'Consejo: ¡Actualiza a Pro para aumentar la velocidad de descarga hasta 8x!';

  @override
  String get downloadsEmptyDesc =>
      'Los videos que descargue del navegador aparecerán y se administrarán aquí.';

  @override
  String get downloadsActive => 'DESCARGANDO';

  @override
  String get downloadsDoneTitle => 'COMPLETADO';

  @override
  String get downloadsWaitingMax =>
      'Esperando... (Máx. 3 descargas simultáneas)';

  @override
  String get downloadsStarting => 'Iniciando...';

  @override
  String get downloadsSpeedPrefix => 'Velocidad: ';

  @override
  String get legalNoYtTitle => 'YouTube no es compatible';

  @override
  String get legalNoYtDesc =>
      'Debido a los Términos de Servicio de Google, no se admiten descargas de YouTube.';

  @override
  String get legalGotIt => 'Entendido';

  @override
  String get legalCopyrightTitle => 'Confirmación de derechos de autor';

  @override
  String get legalCopyrightDesc => 'confirm';

  @override
  String get legalDecline => 'Rechazar';

  @override
  String get legalAgree => 'Aceptar';

  @override
  String get diagnosticsConsentTitle => 'Share diagnostic data';

  @override
  String get diagnosticsConsentSubtitle =>
      'Optional; you can change this in Settings.';

  @override
  String get operationFailed =>
      'The operation could not be completed. Please try again.';

  @override
  String get contentLoadFailed => 'Content could not be loaded.';

  @override
  String get vaultPlaybackFailed => 'The secure file could not be opened.';

  @override
  String get vaultRestoreFailed => 'The file could not be restored.';

  @override
  String get fileMoveFailed => 'The file could not be moved.';

  @override
  String get fileRenameFailed => 'The file could not be renamed.';

  @override
  String get fileDeleteFailed => 'The file could not be deleted.';

  @override
  String get cacheCleanupFailed => 'The cache could not be cleared.';
}
