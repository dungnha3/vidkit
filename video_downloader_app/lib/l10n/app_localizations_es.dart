// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get fileMutationRecoveryPending =>
      'Un cambio de archivo necesita recuperación. Reintentar solo reparará las listas guardadas, sin repetir la operación. Si el aviso continúa, no se pudo confirmar el resultado interrumpido; comprueba tus archivos antes de volver a intentarlo.';

  @override
  String get appTitle => 'VidKit - Video Downloader & Tool';

  @override
  String get navBrowser => 'Navegador';

  @override
  String get navDownloads => 'Descargas';

  @override
  String get navFiles => 'Biblioteca';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get settingsHelpAboutSection => 'Ayuda e información';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsChooseLanguage => 'Elegir idioma';

  @override
  String get settingsLanguageVi => 'Tiếng Việt';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageEs => 'Español';

  @override
  String get settingsLanguageZh => '中文';

  @override
  String get settingsLanguageHi => 'हिन्दी';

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
  String get actionRetry => 'Intentar de nuevo';

  @override
  String get actionCreate => 'Crear';

  @override
  String get actionSave => 'Guardar';

  @override
  String get actionDelete => 'Eliminar';

  @override
  String get actionCopyLink => 'Copiar enlace';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsThemeSystemDescription =>
      'Seguir automáticamente la apariencia del dispositivo';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get vaultSetupPin => 'Configurar nuevo PIN';

  @override
  String get browserSearchHint => 'Ingrese URL o busque...';

  @override
  String get browserSearchSuggestionsEmpty => 'Escribe para buscar…';

  @override
  String browserSuggestionAction(String suggestion) {
    return 'Buscar o abrir $suggestion';
  }

  @override
  String get browserDetectedMediaAction => 'Descargar video detectado';

  @override
  String get browserBackAction => 'Atrás';

  @override
  String get browserAddressBarLabel => 'Dirección y búsqueda';

  @override
  String browserOpenTabsAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Abrir $count pestañas',
      one: 'Abrir 1 pestaña',
    );
    return '$_temp0';
  }

  @override
  String browserRunningDownloadsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count descargas en curso',
      one: '1 descarga en curso',
    );
    return '$_temp0';
  }

  @override
  String get browserMenuAction => 'Abrir menú del navegador';

  @override
  String get browserHistoryAction => 'Historial';

  @override
  String get browserAddBookmarkAction => 'Añadir marcador';

  @override
  String get browserBookmarkNameLabel => 'Nombre';

  @override
  String get browserBookmarkFolderLabel => 'Carpeta';

  @override
  String get browserBookmarkRootFolder => 'Carpeta raíz';

  @override
  String get browserBookmarkNameRequired =>
      'Ingresa un nombre para el marcador';

  @override
  String get browserBookmarkSaved => 'Marcador guardado';

  @override
  String get browserBookmarkDuplicate =>
      'Esta página ya está guardada. No se realizó ningún cambio.';

  @override
  String get browserManageBookmarksAction => 'Administrar marcadores';

  @override
  String get browserDownloadStorageSettingsAction =>
      'Configuración de descargas y almacenamiento';

  @override
  String get browserUserGuideAction => 'Guía de uso';

  @override
  String get browserAddTabAction => 'Añadir pestaña nueva';

  @override
  String get browserCloseTabAction => 'Cerrar pestaña';

  @override
  String get browserTabsTitle => 'Pestañas';

  @override
  String get browserNoOpenTabs => 'No hay pestañas abiertas';

  @override
  String get browserQuickLinksTitle => 'Accesos rápidos';

  @override
  String get browserToolsTitle => 'Herramientas';

  @override
  String get browserAudioDownloadTitle => 'Descargar audio';

  @override
  String get browserAudioDownloadSubtitle => 'Extraer MP3';

  @override
  String get browserCompressVideoTitle => 'Comprimir video';

  @override
  String get browserCompressVideoSubtitle => 'Reducir tamaño del archivo';

  @override
  String get browserComingSoon => 'Próximamente';

  @override
  String get browserDownloadOptionsTitle => 'Elegir calidad';

  @override
  String get downloadOptionsVideoStarted =>
      'La descarga del video comenzó en segundo plano.';

  @override
  String get downloadOptionsAudioStarted =>
      'La descarga del audio comenzó. Se convertirá a MP3.';

  @override
  String get downloadOptionsViewProgress => 'VER PROGRESO';

  @override
  String get downloadOptionsStreamingTitle => 'Video en streaming';

  @override
  String get downloadOptionsNoFormats =>
      'No se encontraron formatos compatibles';

  @override
  String get downloadOptionsAudioStandard => 'Estándar (128 kbps)';

  @override
  String get downloadOptionsAudioHigh => 'Alta calidad (256 kbps)';

  @override
  String get downloadOptionsAudioStudio => 'Calidad de estudio (320 kbps)';

  @override
  String get downloadOptionsDetectedStream => 'Transmisión detectada';

  @override
  String downloadOptionsFormat(String format) {
    return 'Formato: $format';
  }

  @override
  String downloadOptionsResolution(String resolution) {
    return 'Resolución: $resolution';
  }

  @override
  String downloadOptionsEstimatedSize(int size) {
    return 'Tamaño estimado: $size MB';
  }

  @override
  String get downloadOptionsRequiresAccess =>
      'Requiere Pro o un pase para un video';

  @override
  String get downloadOptionsIncluded => 'Incluido';

  @override
  String get downloadOptionsVideoTab => 'Video (MP4)';

  @override
  String get downloadOptionsAudioTab => 'Audio (MP3)';

  @override
  String get browserChooseDownloadPrompt => 'Elige qué descargar';

  @override
  String browserDetectedVideos(int count) {
    return 'Se detectaron $count videos';
  }

  @override
  String get browserBatchGrabberTitle => 'Descarga por lotes';

  @override
  String get browserBatchGrabberSubtitle =>
      'Obtén todo el contenido multimedia de esta página';

  @override
  String get browserUnknownSource => 'Fuente desconocida';

  @override
  String browserVideoFrom(String source) {
    return 'Video de $source';
  }

  @override
  String get browserChooseQualityAction => 'Elegir calidad';

  @override
  String get browserBatchScanning =>
      'Buscando contenido multimedia en esta página…';

  @override
  String get browserAdblockTitle => 'Bloqueador de anuncios';

  @override
  String get browserAdblockDesc => 'Bloquea anuncios y rastreadores';

  @override
  String get clipboardTitle => 'Detección de enlaces del portapapeles';

  @override
  String get clipboardSub =>
      'Comprueba localmente los enlaces copiados al volver a VidKit';

  @override
  String get settingsBrowserSection => 'Navegador';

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
  String get browserBookmarks => 'Marcadores';

  @override
  String get browserBookmarksNestedTitle => 'Carpeta de marcadores';

  @override
  String get browserCreateFolderAction => 'Crear carpeta';

  @override
  String get browserFolderNameLabel => 'Nombre de la carpeta';

  @override
  String get browserFolderNameRequired => 'Ingresa un nombre para la carpeta';

  @override
  String get browserFolderCreated => 'Carpeta creada';

  @override
  String get browserRenameAction => 'Renombrar';

  @override
  String get browserNameRequired => 'Ingresa un nombre';

  @override
  String get browserNameUpdated => 'Nombre actualizado';

  @override
  String get browserEditUrlAction => 'Editar URL';

  @override
  String get browserUrlLabel => 'Dirección web';

  @override
  String get browserUrlRequired => 'Ingresa una URL';

  @override
  String get browserUrlInvalid => 'Ingresa una URL HTTP o HTTPS válida';

  @override
  String get browserUrlUpdated => 'Enlace actualizado';

  @override
  String get browserMoveAction => 'Mover';

  @override
  String get browserMoveTitle => 'Mover a';

  @override
  String get browserCurrentLocation => 'Ubicación actual';

  @override
  String get browserMoved => 'Movido';

  @override
  String get browserDeleteAction => 'Eliminar';

  @override
  String browserDeleteTitle(String name) {
    return '¿Eliminar $name?';
  }

  @override
  String get browserDeleteBookmarkConfirmation =>
      'Esto elimina permanentemente este marcador.';

  @override
  String get browserDeleteFolderConfirmation =>
      'Esto elimina permanentemente esta carpeta y todo lo que contiene.';

  @override
  String get browserDeleted => 'Eliminado';

  @override
  String get browserBookmarksLoading => 'Cargando marcadores';

  @override
  String get browserBookmarksEmpty => 'Aún no hay marcadores';

  @override
  String browserBookmarkOptions(String title) {
    return 'Opciones de $title';
  }

  @override
  String browserOpenFolderAction(String title) {
    return 'Abrir carpeta $title';
  }

  @override
  String browserOpenBookmarkAction(String title) {
    return 'Abrir marcador $title';
  }

  @override
  String get browserHistory => 'Historial';

  @override
  String get browserHistoryClearAction => 'Borrar historial';

  @override
  String get browserHistoryClearShort => 'Borrar';

  @override
  String get browserHistoryClearTitle => '¿Borrar todo el historial?';

  @override
  String get browserHistoryClearConfirmation =>
      'Esto elimina permanentemente todo el historial de navegación de este dispositivo. Se conservan los marcadores y los archivos descargados.';

  @override
  String get settingsBrowserHistorySubtitle =>
      'Elimina permanentemente las páginas visitadas de este dispositivo';

  @override
  String get browserHistoryCleared => 'Historial borrado';

  @override
  String get browserHistoryEmpty => 'Aún no hay historial de navegación';

  @override
  String get browserHistoryToday => 'Hoy';

  @override
  String get browserHistoryYesterday => 'Ayer';

  @override
  String get browserHistoryRemoveAction => 'Eliminar del historial';

  @override
  String get browserHistoryLoading => 'Cargando historial';

  @override
  String get vaultDecrypting => 'Descifrando de forma segura...';

  @override
  String get actionDeletePermanently => 'Eliminar permanentemente';

  @override
  String get vaultDeleteConfirmMsg =>
      '¿Seguro que desea eliminar permanentemente este archivo?';

  @override
  String get vaultDeleteFailedProtected =>
      'No se pudo eliminar el archivo y sigue protegido. Inténtalo de nuevo.';

  @override
  String get vaultEmpty => 'La bóveda está vacía';

  @override
  String get vaultEmptySub => 'Los videos seguros aparecerán aquí';

  @override
  String get onboardingNext => 'Siguiente';

  @override
  String onboardingStepProgress(int current, int total) {
    return 'Paso $current de $total';
  }

  @override
  String get onboardingSkip => 'Omitir';

  @override
  String get onboardingTermsAgree => 'Acepto los ';

  @override
  String get onboardingTerms => 'Términos de uso';

  @override
  String get onboardingPrivacy => 'Política de privacidad';

  @override
  String get onboardingAgreePrompt =>
      'Acepta los Términos de uso para continuar';

  @override
  String get slide1Title => 'Navegación web inteligente';

  @override
  String get slide1Desc =>
      'Busca y explora tus sitios favoritos con un navegador integrado y seguro.';

  @override
  String get slide2Title => 'Detección automática de vídeos';

  @override
  String get slide2Desc =>
      'Solo reproduce un vídeo y la aplicación detectará de inmediato el enlace de descarga.';

  @override
  String get slide3Title => 'Alta calidad y seguridad';

  @override
  String get slide3Desc =>
      'Elige la resolución de descarga y guarda los vídeos cifrados en la Bóveda segura.';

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
  String get settingsFeedbackTitle => 'Enviar comentarios';

  @override
  String get settingsFeedbackSubtitle => 'Cuéntanos tu experiencia';

  @override
  String get feedbackIntro =>
      'Cuéntanos qué ocurrió. Prepararemos un correo para que lo revises y lo envíes.';

  @override
  String get feedbackIssueMediaDetection =>
      'No aparece el botón de descarga ni se detecta el enlace';

  @override
  String get feedbackIssueBrowsing =>
      'La página no carga o falla la navegación';

  @override
  String get feedbackIssueAds => 'Demasiados anuncios molestos';

  @override
  String get feedbackIssueDownloadFailed => 'La descarga falló o se detuvo';

  @override
  String get feedbackIssueSlowDownload => 'La descarga es demasiado lenta';

  @override
  String get feedbackIssuePlayback => 'El vídeo descargado no se reproduce';

  @override
  String get feedbackIssueVault =>
      'Problema con la Bóveda o los archivos ocultos';

  @override
  String get feedbackIssueOther => 'Otros comentarios';

  @override
  String get feedbackDescriptionLabel =>
      'Detalles (opcionales, mínimo 6 caracteres)';

  @override
  String get feedbackDescriptionHint =>
      'Describe lo ocurrido o comparte una idea…';

  @override
  String get feedbackContinueEmail => 'Continuar en el correo';

  @override
  String get feedbackEmailUnavailable =>
      'No se pudo abrir la aplicación de correo. Inténtalo de nuevo.';

  @override
  String get feedbackEmailSubject => 'Comentarios sobre VidKit';

  @override
  String get feedbackEmailCategoriesLabel => 'Tipos de problema';

  @override
  String get feedbackEmailDetailsLabel => 'Detalles';

  @override
  String get downloadsEmptyDesc =>
      'Los videos que descargue del navegador aparecerán y se administrarán aquí.';

  @override
  String get downloadsActive => 'DESCARGANDO';

  @override
  String get downloadsDoneTitle => 'COMPLETADO';

  @override
  String get downloadsWaitingWifi => 'Esperando Wi-Fi';

  @override
  String get wifiOnlyDownloadTitle => 'Descargar solo con Wi-Fi';

  @override
  String get wifiOnlyDownloadSubtitle =>
      'Espera y continúa automáticamente cuando haya Wi-Fi';

  @override
  String get downloadsStarting => 'Iniciando...';

  @override
  String downloadsFailedDetail(String error) {
    return 'Error: $error';
  }

  @override
  String downloadsPausedProgress(int progress) {
    return 'En pausa ($progress%)';
  }

  @override
  String get downloadsWaiting => 'Esperando…';

  @override
  String get downloadsPlaybackFileMissing =>
      'No se encontró el archivo de video descargado.';

  @override
  String get downloadsShareFileMissing =>
      'No se encontró el archivo descargado para compartir.';

  @override
  String get downloadsClearTaskRecord => 'Borrar registro de tarea';

  @override
  String get downloadsCancelTask => 'Cancelar tarea';

  @override
  String get downloadsDiscardTitle => '¿Descartar descarga?';

  @override
  String get downloadsDiscardMessage =>
      'Esto cancelará la descarga y eliminará los datos parciales reanudables.';

  @override
  String get downloadsDiscardConfirm => 'Descartar';

  @override
  String get downloadsDiscardFailed =>
      'No se pudo descartar la descarga. Inténtalo de nuevo.';

  @override
  String get legalNoYtTitle => 'YouTube no es compatible';

  @override
  String get legalNoYtDesc =>
      'Debido a los Términos de Servicio de Google, no se admiten descargas de YouTube.';

  @override
  String get legalNoYtAlternativesTitle => 'Alternativas oficiales';

  @override
  String get legalNoYtAlternativePremium =>
      'Usa YouTube Premium para ver contenido sin conexión de forma oficial';

  @override
  String get legalNoYtAlternativeMusic =>
      'Usa YouTube Music para escuchar música sin conexión';

  @override
  String get legalNoYtAlternativeSites =>
      'Descarga desde otros sitios web compatibles';

  @override
  String get legalGotIt => 'Entendido';

  @override
  String get legalCopyrightTitle => 'Confirmación de derechos de autor';

  @override
  String get legalCopyrightDesc =>
      'Confirmo que creé o soy propietario del contenido seleccionado, que es de dominio público o que tengo autorización para descargarlo. Soy responsable de respetar los derechos de autor y los términos del sitio de origen.';

  @override
  String get legalDecline => 'Rechazar';

  @override
  String get legalAgree => 'Aceptar';

  @override
  String get legalCopyrightNoticeTitle => 'Aviso de derechos de autor';

  @override
  String get legalTermsTitle => 'Términos de uso';

  @override
  String get legalTermsSubtitle => 'Reglas de uso y derechos de autor';

  @override
  String get legalPrivacyTitle => 'Política de privacidad';

  @override
  String get legalPrivacySubtitle => 'Cómo se gestionan los datos';

  @override
  String get legalClose => 'Cerrar';

  @override
  String get legalHelpAndLegal => 'Ayuda y aspectos legales';

  @override
  String get diagnosticsConsentTitle => 'Compartir datos de diagnóstico';

  @override
  String get diagnosticsConsentSubtitle =>
      'Es opcional; puedes cambiarlo en Ajustes.';

  @override
  String get adPrivacyOptionsTitle => 'Opciones de privacidad de anuncios';

  @override
  String get adPrivacyOptionsSubtitle =>
      'Revisa cómo usa Google los datos para los anuncios';

  @override
  String get adPrivacyOptionsUpdated =>
      'Se actualizaron tus opciones de privacidad de anuncios.';

  @override
  String get adPrivacyOptionsUnavailable =>
      'Las opciones de privacidad de anuncios no están disponibles ahora.';

  @override
  String get adPrivacyOptionsError =>
      'No se pudieron abrir las opciones de privacidad de anuncios. Inténtalo de nuevo.';

  @override
  String get operationFailed =>
      'No se pudo completar la operación. Inténtalo de nuevo.';

  @override
  String get contentLoadFailed => 'No se pudo cargar el contenido.';

  @override
  String get vaultPlaybackFailed => 'No se pudo abrir el archivo seguro.';

  @override
  String get vaultRestoreFailed => 'No se pudo restaurar el archivo.';

  @override
  String get fileMoveFailed => 'No se pudo mover el archivo.';

  @override
  String get fileRenameFailed => 'No se pudo cambiar el nombre del archivo.';

  @override
  String get fileDeleteFailed => 'No se pudo eliminar el archivo.';

  @override
  String get cacheCleanupFailed => 'No se pudo borrar la caché.';

  @override
  String get settingsClearCacheTitle => 'Borrar caché del navegador';

  @override
  String get settingsClearCacheSubtitle =>
      'Elimina datos temporales de sitios y de la aplicación';

  @override
  String get clearCacheDialogTitle => '¿Borrar la caché del navegador?';

  @override
  String get clearCacheDialogDescription =>
      'Esto elimina datos temporales de sitios web y de la aplicación. Se conservan las cookies, el historial, los marcadores y los archivos descargados.';

  @override
  String get clearCacheConfirm => 'Borrar caché';

  @override
  String get cacheCleanupInProgress => 'Borrando caché del navegador';

  @override
  String get cacheCleanupSuccess => 'Caché del navegador borrada.';

  @override
  String get subscriptionTitle => 'Desbloquea más de VidKit';

  @override
  String get settingsProMemberTitle => 'Miembro Pro';

  @override
  String get settingsUpgradeProTitle => 'Mejorar a Pro';

  @override
  String get settingsUpgradeProDescription =>
      'Desbloquea calidad 4K, descargas por lotes y uso sin anuncios';

  @override
  String get settingsAppVersion => 'Versión de la aplicación';

  @override
  String get settingsLoading => 'Cargando…';

  @override
  String get settingsDefaultBrowserTitle =>
      'Establecer como navegador predeterminado';

  @override
  String get settingsDefaultBrowserSubtitle =>
      'Abrir enlaces de video compatibles en VidKit';

  @override
  String get settingsSaveLocationTitle => 'Ubicación para guardar archivos';

  @override
  String settingsSaveLocationChanged(String path) {
    return 'La ubicación de guardado cambió a: $path';
  }

  @override
  String get settingsOpenSourceLicenses => 'Licencias de código abierto';

  @override
  String get settingsOpenSourceLicensesSubtitle =>
      'Ver bibliotecas de terceros';

  @override
  String get subscriptionSubtitle => 'Elige un plan que te funcione.';

  @override
  String get subscriptionBenefitNoAds => 'Navegación y descargas sin anuncios';

  @override
  String get subscriptionBenefit4k => 'Calidad de descarga 4K';

  @override
  String get subscriptionBenefitBatchDownloads => 'Descargas por lotes';

  @override
  String get subscriptionBenefitFastDownloads =>
      'Descargas multihilo más rápidas';

  @override
  String get subscriptionLoadingPackages => 'Cargando planes…';

  @override
  String get subscriptionPackagesUnavailable =>
      'No hay planes de suscripción disponibles actualmente.';

  @override
  String get subscriptionPackagesError =>
      'No pudimos cargar los planes de suscripción.';

  @override
  String get subscriptionRetry => 'Reintentar';

  @override
  String get subscriptionPurchase => 'Continuar';

  @override
  String get subscriptionPurchaseSuccess => 'Tu acceso Pro está activo.';

  @override
  String get subscriptionPurchaseFailed => 'No se completó la compra.';

  @override
  String get subscriptionPurchaseCancelled =>
      'Compra cancelada. Puedes intentarlo de nuevo cuando quieras.';

  @override
  String get settingsPreferenceSaving => 'Guardando preferencia…';

  @override
  String get settingsPreferenceLoadFailed =>
      'No se pudo cargar la preferencia guardada.';

  @override
  String get settingsPreferenceSaveFailed =>
      'No se pudo guardar la preferencia.';

  @override
  String get settingsPreferenceRetry => 'Reintentar';

  @override
  String get subscriptionRestore => 'Restaurar compras';

  @override
  String get subscriptionRestoreSuccess => 'Tus compras se restauraron.';

  @override
  String get subscriptionRestoreNoPurchases =>
      'No se encontraron compras activas.';

  @override
  String get subscriptionRestoreFailed =>
      'No se pudieron restaurar tus compras.';

  @override
  String get subscriptionTerms => 'Términos de uso';

  @override
  String get subscriptionPrivacy => 'Política de privacidad';

  @override
  String get subscriptionManage => 'Gestionar suscripción';

  @override
  String get subscriptionManageFailed =>
      'No se pudo abrir la gestión de la suscripción.';

  @override
  String get subscriptionActiveRecurring =>
      'Tu suscripción recurrente está activa.';

  @override
  String get subscriptionActiveLifetime => 'Tu compra de por vida está activa.';

  @override
  String get subscriptionActivePro => 'Tu acceso Pro está activo.';

  @override
  String subscriptionRecurringDisclosure(String price, String period) {
    return '$price por $period. Se renueva automáticamente hasta que la canceles en la tienda. El acceso continúa durante el período pagado.';
  }

  @override
  String subscriptionPrepaidDisclosure(String price, String period) {
    return '$price por $period. Este plan prepago no se renueva automáticamente.';
  }

  @override
  String subscriptionLifetimeDisclosure(String price) {
    return '$price en un solo pago. Sin renovación automática; sujeto a las reglas de restauración de la tienda.';
  }

  @override
  String subscriptionStoreDisclosure(String price) {
    return 'La tienda confirmará las condiciones de cobro de $price antes de la compra.';
  }

  @override
  String subscriptionPeriodDays(int count) {
    return '$count días';
  }

  @override
  String subscriptionPeriodWeeks(int count) {
    return '$count semanas';
  }

  @override
  String subscriptionPeriodMonths(int count) {
    return '$count meses';
  }

  @override
  String subscriptionPeriodYears(int count) {
    return '$count años';
  }

  @override
  String get subscriptionDurationLifetime => 'De por vida';

  @override
  String get subscriptionDurationUnknown => 'Suscripción';

  @override
  String get subscriptionRewardedWatch => 'Ver un anuncio: Pro para un video';

  @override
  String get subscriptionRewardedWatching => 'Abriendo anuncio…';

  @override
  String get subscriptionRewardedSuccess =>
      'Tienes listo un pase Pro para un video.';

  @override
  String get subscriptionRewardedUnavailable =>
      'No hay ningún anuncio con recompensa disponible ahora.';

  @override
  String get subscriptionRewardedDismissed =>
      'Mira el anuncio completo para desbloquear Pro en un video.';

  @override
  String get subscriptionRewardedFailed =>
      'No se pudo mostrar el anuncio con recompensa.';

  @override
  String get subscriptionRewardedPassReady => '1 pase Pro para video listo';

  @override
  String get subscriptionRewardedScope =>
      'El pase del anuncio solo aplica calidad y velocidad Pro a una descarga. Los anuncios y las descargas por lotes siguen bloqueados.';

  @override
  String get onboardingStart => 'Comenzar';

  @override
  String get onboardingTermsConnector => ' y la ';

  @override
  String get clipboardUnknownLink => 'enlace';

  @override
  String clipboardLinkDetected(String domain) {
    return 'Se detectó un enlace en el portapapeles: $domain';
  }

  @override
  String get actionOpen => 'Abrir';

  @override
  String downloadCompletedSingle(String title) {
    return 'Descarga completada: $title';
  }

  @override
  String downloadCompletedMultiple(String title, int count) {
    return 'Descarga completada: $title\ny $count vídeos más';
  }

  @override
  String get actionPlay => 'Reproducir';

  @override
  String get actionShare => 'Compartir';

  @override
  String get shareSheetTitle => 'Compartir archivo';

  @override
  String get shareGenericAction => 'Compartir';

  @override
  String get shareWhatsAppAction => 'WhatsApp';

  @override
  String get shareTelegramAction => 'Telegram';

  @override
  String get shareCopyLinkAction => 'Copiar enlace';

  @override
  String get shareCopied => 'Ruta del archivo copiada.';

  @override
  String get shareCompleted => 'Compartido correctamente.';

  @override
  String get shareFailed => 'No se pudo compartir. Inténtalo de nuevo.';

  @override
  String get actionSecure => 'Proteger';

  @override
  String get vaultMoveTitle => 'Mover a la bóveda';

  @override
  String get vaultMoveDescription =>
      'Mover a la bóveda cifra este archivo y elimina su copia pública de Archivos.';

  @override
  String get vaultMoveCollisionWarning =>
      'Ya existe un archivo con este nombre en la bóveda. El archivo protegido existente no se sobrescribirá.';

  @override
  String get actionMove => 'Mover';

  @override
  String get vaultPinSetupRequired =>
      'Primero configura un PIN de la bóveda en Ajustes.';

  @override
  String get vaultProRequired => 'La seguridad de la bóveda requiere VIP/Pro.';

  @override
  String get vaultMoveAuthenticationTitle =>
      'Autentícate para mover a la bóveda';

  @override
  String get vaultMoveSuccess =>
      'El archivo se movió a la bóveda correctamente.';

  @override
  String filesVaultMoveProgress(String filename) {
    return 'Cifrando y moviendo $filename a la bóveda';
  }

  @override
  String get guideNext => 'Siguiente';

  @override
  String get guideDone => 'Listo';

  @override
  String get guideBrowseAction => 'Buscar un video';

  @override
  String get guideBrowseTitle => 'Navegar y descargar';

  @override
  String get guideBrowseSubtitle =>
      'Detecta contenido en una página y elige qué guardar';

  @override
  String get guideBrowseStep1Title => 'Abre la página del video';

  @override
  String get guideBrowseStep1Description =>
      'Usa el navegador integrado para abrir la página del video que tienes permiso para descargar.';

  @override
  String get guideBrowseStep2Title => 'Deja que VidKit detecte el contenido';

  @override
  String get guideBrowseStep2Description =>
      'Inicia la reproducción si hace falta. Cuando se detecte contenido, abre la acción correspondiente.';

  @override
  String get guideBrowseStep3Title => 'Elige y descarga';

  @override
  String get guideBrowseStep3Description =>
      'Revisa los formatos y la calidad disponibles y elige Descargar.';

  @override
  String get guidePasteTitle => 'Pegar un enlace compartido';

  @override
  String get guidePasteSubtitle =>
      'Previsualiza y descarga un enlace de video compartido';

  @override
  String get guidePasteStep1Title => 'Copia el enlace de la página';

  @override
  String get guidePasteStep1Description =>
      'Usa Compartir o Copiar enlace en la aplicación de origen. Descarga solo contenido autorizado.';

  @override
  String get guidePasteStep2Title => 'Previsualiza y descarga';

  @override
  String get guidePasteStep2Description =>
      'Pega el enlace, espera la vista previa y reproduce el video si es necesario. Descargar aparece solo cuando VidKit encuentra contenido real.';

  @override
  String get guideVaultTitle => 'Usar la bóveda segura';

  @override
  String get guideVaultSubtitle =>
      'Protege archivos privados con un PIN y cifrado';

  @override
  String get guideVaultStep1Title => 'Configurar un PIN de la bóveda';

  @override
  String get guideVaultStep1Description =>
      'Abre la bóveda y crea tu PIN de 4 dígitos antes de mover archivos privados.';

  @override
  String get guideVaultStep2Title => 'Mover archivos a la bóveda';

  @override
  String get guideVaultStep2Description =>
      'En Archivos, elige Mover a la bóveda. VidKit cifra el archivo y elimina su copia pública.';

  @override
  String get guideVaultStep3Title => 'Acceder a archivos protegidos';

  @override
  String get guideVaultStep3Description =>
      'Desbloquea la bóveda con tu PIN para ver o reproducir archivos cifrados en VidKit.';

  @override
  String get guideAudioTitle => 'Audio y listas de reproducción';

  @override
  String get guideAudioSubtitle =>
      'Extrae audio, reprodúcelo en segundo plano y organiza listas';

  @override
  String get guideAudioStep1Title => 'Extraer audio de un video';

  @override
  String get guideAudioStep1Description =>
      'En Archivos, abre las acciones de un video descargado y elige Extraer audio (M4A).';

  @override
  String get guideAudioStep2Title => 'Reproducir audio en segundo plano';

  @override
  String get guideAudioStep2Description =>
      'Sigue escuchando cuando se apague la pantalla o cambies de aplicación.';

  @override
  String get guideAudioStep3Title => 'Organizar listas de reproducción';

  @override
  String get guideAudioStep3Description =>
      'Abre Listas de reproducción desde Archivos, crea una lista y añade archivos de audio o video guardados.';

  @override
  String get guideAudioBackgroundPlaybackLabel =>
      'Reproducción en segundo plano';

  @override
  String get browserGuideQueueTitle => 'Cola de descargas';

  @override
  String get browserGuideQueueDescription =>
      'VidKit descarga hasta 3 archivos a la vez. Los demás esperan y empiezan automáticamente cuando queda un espacio libre.';

  @override
  String get browserUserGuideSubtitle =>
      'Conoce lo esencial del navegador, la privacidad y las descargas';

  @override
  String get browserGuideAdBlockGlobalTitle =>
      'Activar o desactivar la protección';

  @override
  String get browserGuideAdBlockGlobalDescription =>
      'Ve a Ajustes > Navegador > Bloqueador de anuncios para controlar el bloqueo de anuncios y rastreadores en todo el navegador.';

  @override
  String get browserGuideAdBlockStatusTitle =>
      'Comprobar la protección de una página';

  @override
  String get browserGuideAdBlockStatusDescription =>
      'El escudo de la barra de direcciones indica que la protección está activa. El número a su lado muestra cuántas solicitudes se bloquearon en esa página.';

  @override
  String get browserGuideVaultStorageTitle =>
      'Mover archivos privados a la bóveda';

  @override
  String get browserGuideVaultStorageDescription =>
      'En Archivos, abre las acciones de un archivo y elige Mover a la bóveda. VidKit lo cifra y elimina la copia pública.';

  @override
  String get browserGuideVaultDecoyTitle => 'Configurar un PIN señuelo';

  @override
  String get pasteScreenTitle => 'Pegar enlace';

  @override
  String get pasteScreenPrompt =>
      'Pega un enlace de TikTok, Facebook u otra página de video compatible';

  @override
  String get pasteUrlHint => 'https://example.com/video';

  @override
  String get pasteResolveAction => 'Previsualizar y buscar video';

  @override
  String get pasteResolving => 'Abriendo vista previa…';

  @override
  String get pastePreviewReady => 'Vista previa lista';

  @override
  String get pastePlayToDetect =>
      'Reproduce la vista previa para detectar el contenido. Si no aparece Descargar, esta página no es compatible.';

  @override
  String pasteMediaDetected(int count, String source) {
    return 'Se detectaron $count videos de $source';
  }

  @override
  String get pasteDownloadAction => 'Descargar';

  @override
  String get pastePreviewAction => 'Vista previa';

  @override
  String get pasteRetryAction => 'Reintentar';

  @override
  String get pasteChangeLinkAction => 'Cambiar enlace';

  @override
  String get pasteInvalidLink => 'Introduce un enlace HTTPS público válido.';

  @override
  String get pasteOpenError =>
      'No se pudo abrir el enlace. Comprueba la conexión y reintenta.';

  @override
  String get pastePrivateAddressBlocked =>
      'No se puede abrir un destino de red privada.';

  @override
  String get pasteNetworkUnavailable =>
      'No se pudo alcanzar el destino. Comprueba la conexión y reintenta.';

  @override
  String get pasteClipboardAction => 'Pegar desde el portapapeles';

  @override
  String get pasteLocalVideoAction => 'Elegir un video del dispositivo';

  @override
  String get pasteCancelAction => 'Cancelar';

  @override
  String get pasteNoMediaAction => '¿No se encontró el video?';

  @override
  String get pasteNoMediaTitle => 'No se encontró un video descargable';

  @override
  String get pasteNoMediaDescription =>
      'Primero reproduce el video en la vista previa. Si ya lo hiciste, reintenta o prueba otro enlace público.';

  @override
  String get pasteDownloadStarted => 'Descarga iniciada';

  @override
  String get pasteDownloadStartedDescription =>
      'El video se añadió a Descargas y continuará en segundo plano.';

  @override
  String get filesLibraryTitle => 'Biblioteca';

  @override
  String get filesVaultShortcut => 'Bóveda';

  @override
  String get filesOpenVault => 'Abrir la bóveda segura';

  @override
  String get filesFilterTooltip => 'Filtrar archivos';

  @override
  String get filesMoreOptions => 'Más opciones';

  @override
  String get filesFilterAll => 'Todos';

  @override
  String get filesFilterVideo => 'Vídeos';

  @override
  String get filesFilterAudio => 'Audio (MP3)';

  @override
  String get filesPlaylists => 'Listas de reproducción';

  @override
  String get playlistCreateTitle => 'Crear lista de reproducción';

  @override
  String get playlistNameLabel => 'Nombre de la lista';

  @override
  String get playlistEmptyTitle => 'Aún no hay listas de reproducción';

  @override
  String get playlistEmptyDescription =>
      'Crea una para organizar el audio y los videos guardados.';

  @override
  String playlistItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
      zero: 'Ningún elemento',
    );
    return '$_temp0';
  }

  @override
  String playlistOptionsTooltip(String name) {
    return 'Opciones de $name';
  }

  @override
  String get playlistPlayTooltip => 'Reproducir lista';

  @override
  String get playlistDetailEmptyTitle => 'Esta lista está vacía';

  @override
  String get playlistDetailEmptyDescription =>
      'Añade archivos desde la Biblioteca para empezar a escuchar.';

  @override
  String playlistRemoveTooltip(String name) {
    return 'Quitar $name de la lista';
  }

  @override
  String get playlistUnavailableTitle => 'Lista no disponible';

  @override
  String playlistMissingFileLabel(String name) {
    return '$name ya no está en el dispositivo';
  }

  @override
  String get playlistNoPlayableTitle => 'No hay archivos reproducibles';

  @override
  String get playlistNoPlayableDescription =>
      'Quita los archivos que ya no están en este dispositivo antes de reproducir la lista.';

  @override
  String get filesActionAddToPlaylist => 'Añadir a la lista';

  @override
  String get playlistSelectTitle => 'Añadir a la lista';

  @override
  String get playlistAddFilesAction => 'Añadir archivos';

  @override
  String playlistAddedSuccess(String name) {
    return 'Añadido a $name';
  }

  @override
  String get playlistLoading => 'Cargando listas de reproducción';

  @override
  String get playlistLoadError =>
      'No se pudieron cargar las listas de reproducción';

  @override
  String get playlistLoadErrorDescription =>
      'No se pudieron cargar tus listas. Inténtalo de nuevo.';

  @override
  String get playlistRetry => 'Intentar de nuevo';

  @override
  String get playlistNameRequired =>
      'Se necesita un nombre para la lista de reproducción.';

  @override
  String get playlistOperationFailed =>
      'No se pudo guardar el cambio. Inténtalo de nuevo.';

  @override
  String get playlistRenameTitle => 'Cambiar nombre de la lista';

  @override
  String get playlistDeleteTitle => '¿Eliminar lista de reproducción?';

  @override
  String get playlistDeleteDescription =>
      'Los archivos multimedia permanecerán en este dispositivo.';

  @override
  String get playlistDeleteAction => 'Eliminar lista';

  @override
  String get playlistRemoveTitle => '¿Quitar archivo de la lista?';

  @override
  String get playlistRemoveDescription =>
      'El archivo multimedia permanecerá en este dispositivo.';

  @override
  String get playlistRemoveAction => 'Quitar';

  @override
  String get filesDeviceMedia => 'Contenido de este dispositivo';

  @override
  String get deviceMediaLoading => 'Cargando videos';

  @override
  String get deviceMediaPermissionDenied =>
      'El acceso a los videos no está disponible';

  @override
  String get deviceMediaError =>
      'No se pudieron cargar los videos de este dispositivo.';

  @override
  String get deviceMediaOpenSettings => 'Abrir ajustes';

  @override
  String get deviceMediaLoadMore => 'Cargar más videos';

  @override
  String get deviceMediaLoadingMore => 'Cargando más videos';

  @override
  String get deviceMediaAllLoaded =>
      'Todos los videos disponibles están cargados';

  @override
  String get deviceMediaEmpty => 'No se encontraron videos en este dispositivo';

  @override
  String get filesSettings => 'Ajustes';

  @override
  String get filesEmpty => 'Aún no hay archivos descargados';

  @override
  String get filesLoadError =>
      'No se pudieron cargar tus archivos descargados.';

  @override
  String get filesFilterAudioName => 'Audio';

  @override
  String get filesFilterVideoName => 'Vídeo';

  @override
  String filesFilteredEmpty(String type) {
    return 'Ningún archivo de $type coincide con este filtro.';
  }

  @override
  String get filesShowAll => 'Mostrar todos los archivos';

  @override
  String get filesRefresh => 'Actualizar archivos';

  @override
  String get filesLoading => 'Cargando archivos descargados';

  @override
  String filesFileOptions(String filename) {
    return 'Opciones para $filename';
  }

  @override
  String filesActionSheetLabel(String filename) {
    return 'Acciones para el archivo $filename';
  }

  @override
  String get filesActionPlayVideo => 'Reproducir vídeo';

  @override
  String get filesActionPlayAudio => 'Reproducir audio';

  @override
  String get filesActionExtractAudio => 'Extraer audio (M4A)';

  @override
  String filesAudioExtracting(String filename) {
    return 'Extrayendo audio de $filename…';
  }

  @override
  String filesAudioSaved(String filename) {
    return 'Audio guardado como $filename.';
  }

  @override
  String get filesAudioFailed =>
      'No se pudo extraer el audio. Inténtalo de nuevo.';

  @override
  String get filesVaultSetupTitle => 'Configura el PIN de la bóveda segura';

  @override
  String get filesVaultAccessTitle => 'Introduce el PIN de la bóveda segura';

  @override
  String get filesVaultSetupDescription =>
      'Crea un PIN de 4 dígitos para proteger tus vídeos privados.';

  @override
  String get filesVaultAccessDescription =>
      'Introduce tu PIN para abrir la bóveda segura.';

  @override
  String get filesVaultPrimaryPinHint => 'PIN principal';

  @override
  String get filesVaultAccessPinHint => 'PIN';

  @override
  String get filesVaultDecoyDescription =>
      'Opcional: un PIN señuelo abre una bóveda vacía si alguien te obliga a desbloquearla.';

  @override
  String get filesVaultDecoyPinHint => 'PIN señuelo (abre una bóveda vacía)';

  @override
  String get filesVaultCreatePin => 'Crear PIN';

  @override
  String get filesVaultSetupFailed =>
      'La configuración de Vault falló. Puedes volver a intentarlo.';

  @override
  String get filesVaultSetupSavedRetry =>
      'Tu PIN se guardó, pero Vault aún no pudo abrirse. Desbloquéalo con ese PIN para continuar.';

  @override
  String get filesVaultSecurityUnavailable =>
      'La seguridad de Vault no está disponible temporalmente. Inténtalo de nuevo.';

  @override
  String get filesVaultBiometricFallback =>
      'El desbloqueo biométrico no está disponible. Introduce tu PIN para continuar.';

  @override
  String get filesVaultBiometricCancelled =>
      'Se canceló el desbloqueo biométrico. Introduce tu PIN para continuar.';

  @override
  String get vaultIndexLoadFailed =>
      'No se pudieron cargar los archivos de Vault. Tus archivos protegidos siguen a salvo.';

  @override
  String get filesVaultOpenAction => 'Abrir bóveda';

  @override
  String get filesVaultPinLengthError => 'Introduce exactamente 4 dígitos.';

  @override
  String get filesVaultDecoyPinLengthError =>
      'Introduce 4 dígitos o deja vacío el PIN señuelo.';

  @override
  String get filesVaultDecoyPinMatchError =>
      'El PIN señuelo debe ser distinto del PIN principal.';

  @override
  String get filesVaultPinCreated => 'Se creó el PIN de la bóveda segura.';

  @override
  String filesVaultLocked(int seconds) {
    return 'La bóveda segura está bloqueada. Inténtalo de nuevo en $seconds segundos.';
  }

  @override
  String filesVaultWrongPin(int attempts) {
    return 'PIN incorrecto. Quedan $attempts intentos.';
  }

  @override
  String get filesVaultWipeTitle => 'Bóveda segura bloqueada';

  @override
  String get filesVaultWipeAttemptsExceeded =>
      'Demasiados intentos de PIN incorrectos.';

  @override
  String get filesVaultWipeDescription =>
      'Puedes esperar a que termine el bloqueo o borrar permanentemente todos los archivos y PIN de la bóveda segura para restablecerla. Esta acción no se puede deshacer.';

  @override
  String get filesVaultWipeAction => 'Borrar datos de la bóveda';

  @override
  String get filesVaultWipeAuthTitle =>
      'Autentícate para borrar los datos de la bóveda segura';

  @override
  String get filesVaultWipeSuccess =>
      'Los datos de la bóveda segura se borraron y restablecieron.';

  @override
  String get filesVaultWipeFailed =>
      'No se pudo completar el restablecimiento de la bóveda segura. Revisa la bóveda antes de volver a intentarlo.';

  @override
  String get filesActionMoveToVault => 'Mover a la bóveda segura';

  @override
  String get filesActionRename => 'Cambiar nombre';

  @override
  String get filesActionShare => 'Compartir archivo';

  @override
  String get filesActionDelete => 'Eliminar archivo';

  @override
  String get filesRenameTitle => 'Cambiar nombre';

  @override
  String get filesRenameHint => 'Nuevo nombre del archivo';

  @override
  String get filesRenameAction => 'Cambiar nombre';

  @override
  String filesDeleteTitle(String filename) {
    return '¿Eliminar $filename?';
  }

  @override
  String filesDeleteConfirmation(String filename) {
    return 'Esto eliminará permanentemente $filename de este dispositivo.';
  }

  @override
  String get settingsClearCookiesTitle => 'Borrar cookies';

  @override
  String get settingsClearCookiesSubtitle =>
      'Es posible que debas volver a iniciar sesión en los sitios web';

  @override
  String get clearCookiesDialogTitle =>
      '¿Borrar todas las cookies del navegador?';

  @override
  String get clearCookiesDialogDescription =>
      'Esto cierra tu sesión en los sitios web de VidKit. Se conservan el historial, los marcadores y los archivos descargados.';

  @override
  String get clearCookiesConfirm => 'Borrar cookies';

  @override
  String get clearCookiesInProgress => 'Borrando cookies del navegador';

  @override
  String get clearCookiesFailed =>
      'No se pudieron borrar las cookies. Inténtalo de nuevo.';

  @override
  String get clearCookiesSuccess => 'Cookies del navegador borradas.';

  @override
  String get settingsDownloadsStorageSection => 'Descargas y almacenamiento';

  @override
  String get settingsDownloadNotificationsTitle => 'Notificaciones de descarga';

  @override
  String get settingsDownloadNotificationsSubtitle =>
      'Muestra el progreso y avisos al completar o fallar una descarga';

  @override
  String get settingsBackgroundDownloadsTitle =>
      'Fiabilidad de descargas en segundo plano';

  @override
  String get settingsBackgroundDownloadsSubtitle =>
      'Revisa los ajustes de batería de Android para descargas largas';

  @override
  String get batteryOptimizationDialogTitle =>
      '¿Reducir las interrupciones de descarga?';

  @override
  String get batteryOptimizationDialogDescription =>
      'Android puede pausar descargas largas para ahorrar batería. Puedes revisar VidKit de forma opcional en los ajustes de batería del sistema. Permitir actividad en segundo plano sin restricciones puede consumir más batería.';

  @override
  String get batteryOptimizationNotNow => 'Ahora no';

  @override
  String get batteryOptimizationOpenSettings => 'Abrir ajustes';

  @override
  String get batteryOptimizationAlreadyEnabled =>
      'VidKit ya puede ejecutarse sin optimización de batería.';

  @override
  String get batteryOptimizationSettingsOpened =>
      'Se abrieron los ajustes de batería. Elige VidKit si quieres permitir actividad en segundo plano.';

  @override
  String get batteryOptimizationUnsupported =>
      'Los ajustes de optimización de batería solo están disponibles en Android.';

  @override
  String get batteryOptimizationOpenFailed =>
      'No se pudieron abrir los ajustes de batería. Inténtalo de nuevo.';

  @override
  String get settingsRetryFailedTitle => 'Reintentar descargas fallidas';

  @override
  String get settingsRetryFailedSubtitle =>
      'Volver a poner las descargas fallidas en la cola';

  @override
  String get settingsRetryFailedInProgress => 'Reintentando descargas fallidas';

  @override
  String get settingsRetryFailedNone =>
      'No hay descargas fallidas para reintentar.';

  @override
  String settingsRetryFailedSuccess(int count) {
    return 'Descargas fallidas devueltas a la cola: $count.';
  }

  @override
  String settingsRetryFailedPartial(int retried, int failed) {
    return 'Devueltas a la cola: $retried. No se pudieron reintentar: $failed.';
  }

  @override
  String get settingsRetryFailedError =>
      'No se pudieron volver a poner en cola las descargas fallidas. Inténtalo de nuevo.';

  @override
  String get settingsClearCompletedTitle =>
      'Borrar registros de descargas completadas';

  @override
  String get settingsClearCompletedSubtitle =>
      'Los archivos descargados permanecen en el dispositivo';

  @override
  String get settingsClearCompletedDialogTitle =>
      '¿Borrar los registros completados?';

  @override
  String get settingsClearCompletedDialogDescription =>
      'Esto solo elimina de la lista los registros de descargas completadas. Los archivos descargados permanecen en el dispositivo.';

  @override
  String get settingsClearCompletedConfirm => 'Borrar registros';

  @override
  String get settingsClearCompletedInProgress =>
      'Borrando registros de descargas completadas';

  @override
  String get settingsClearCompletedNone =>
      'No hay registros de descargas completadas para borrar.';

  @override
  String settingsClearCompletedSuccess(int count) {
    return 'Registros de descargas completadas borrados: $count.';
  }

  @override
  String settingsClearCompletedPartial(int cleared, int failed) {
    return 'Borrados: $cleared. No se pudieron borrar: $failed.';
  }

  @override
  String get settingsClearCompletedError =>
      'No se pudieron borrar los registros de descargas completadas. Inténtalo de nuevo.';

  @override
  String get settingsPrivacySecuritySection => 'Privacidad y seguridad';

  @override
  String get settingsDiagnosticsSubtitle =>
      'Opcional. Comparte información de la aplicación y el dispositivo, eventos de uso y detalles de fallos con Google Firebase.';

  @override
  String get settingsDiagnosticsUpdating =>
      'Actualizando la preferencia de datos de diagnóstico';

  @override
  String get settingsDiagnosticsUpdateFailed =>
      'No se pudo actualizar el uso compartido de diagnósticos. Inténtalo de nuevo.';

  @override
  String get notificationPermissionTitle =>
      'Mantente al tanto de las descargas';

  @override
  String get notificationPermissionDescription =>
      'VidKit puede mostrar el progreso y avisarte cuando un archivo termine o falle. Puedes cambiarlo más tarde en Ajustes.';

  @override
  String get notificationPermissionNotNow => 'Ahora no';

  @override
  String get notificationPermissionContinue => 'Continuar';

  @override
  String get notificationPermissionDenied =>
      'Las notificaciones de descarga siguen desactivadas. Puedes activarlas más tarde en los ajustes del sistema.';

  @override
  String get vaultLockedTitle => 'La bóveda segura está bloqueada';

  @override
  String get vaultLockedDescription =>
      'Autentícate de nuevo para continuar o sal de la bóveda segura.';

  @override
  String get vaultCurrentPinLabel => 'PIN actual';

  @override
  String get vaultUnlockAction => 'Desbloquear';

  @override
  String get vaultUseBiometricsAction => 'Usar biometría';

  @override
  String get vaultRestoring => 'Restaurando…';

  @override
  String vaultFileOptions(String filename) {
    return 'Opciones para $filename';
  }

  @override
  String get vaultPlaySecureAction => 'Reproducir de forma segura';

  @override
  String get vaultRestoreAction => 'Restaurar en la biblioteca';

  @override
  String vaultRestoreCollisionMessage(String filename) {
    return 'Ya existe un archivo llamado \"$filename\". ¿Restaurarlo como una copia independiente?';
  }

  @override
  String vaultFilesProtected(int count) {
    return 'Cifrado · $count archivos protegidos';
  }

  @override
  String get vaultSettingsTooltip => 'Ajustes de la bóveda';

  @override
  String get vaultSettingsAuthenticationTitle =>
      'Autentícate para abrir los ajustes de la bóveda';

  @override
  String get vaultAuthenticationTitle => 'Autenticar acceso a la bóveda';

  @override
  String get vaultAuthenticateAction => 'Autenticar';

  @override
  String get vaultSettingsTitle => 'Ajustes de seguridad';

  @override
  String get vaultSettingsLockedTitle =>
      'Los ajustes de la bóveda están bloqueados';

  @override
  String get vaultLeaveSettingsAction => 'Salir de los ajustes de la bóveda';

  @override
  String get vaultPinManagementSection => 'Gestión del PIN';

  @override
  String get vaultChangePrimaryPinTitle => 'Cambiar PIN principal';

  @override
  String get vaultChangePrimaryPinSubtitle =>
      'Se usa para desbloquear tus archivos privados';

  @override
  String get vaultSetDecoyPinTitle => 'Configurar PIN señuelo';

  @override
  String get vaultSetDecoyPinSubtitle =>
      'Abre una bóveda vacía si te obligan a desbloquear';

  @override
  String get vaultBiometricsSection => 'Biometría';

  @override
  String get vaultBiometricUnlockTitle => 'Desbloquear con huella o rostro';

  @override
  String get vaultAuthenticatePinChangeTitle => 'Autenticar cambio de PIN';

  @override
  String get vaultNewPrimaryPinHint => 'PIN nuevo (4 dígitos)';

  @override
  String get vaultNewDecoyPinHint => 'PIN señuelo (4 dígitos)';

  @override
  String get vaultPrimaryPinDescription =>
      'Este PIN abre la bóveda segura que contiene tus archivos privados.';

  @override
  String get vaultDecoyPinDescription =>
      'El PIN señuelo abre una bóveda vacía si alguien te obliga a desbloquear. Debe ser diferente del PIN principal.';

  @override
  String get vaultPinUpdated => 'PIN actualizado.';

  @override
  String get vaultCredentialUpdateFailed =>
      'No se pudo guardar el PIN. Tu PIN anterior sigue activo. Inténtalo de nuevo.';

  @override
  String get vaultBiometricSupportUnavailable =>
      'El desbloqueo biométrico no está disponible en este dispositivo.';

  @override
  String get vaultBiometricChecking =>
      'Comprobando la disponibilidad biométrica…';

  @override
  String get vaultBiometricEnableCancelled =>
      'Se canceló la configuración biométrica. La opción sigue desactivada.';

  @override
  String get vaultBiometricEnableFailed =>
      'No se pudo actualizar el desbloqueo biométrico. Inténtalo de nuevo.';

  @override
  String get vaultPrimaryDecoyMatchError =>
      'El PIN principal debe ser distinto del PIN señuelo.';

  @override
  String get fakeVaultTitle => 'Mis videos';

  @override
  String get fakeVaultFlutterIntro => 'Conceptos básicos de Flutter';

  @override
  String get fakeVaultCookingBasics => 'Cocina básica';

  @override
  String get fakeVaultMorningExercise => 'Ejercicio matutino';

  @override
  String get playerBack => 'Atrás';

  @override
  String get playerPictureInPicture => 'Imagen en imagen';

  @override
  String get playerMoreOptions => 'Más opciones de reproducción';

  @override
  String get playerPrevious => 'Video anterior';

  @override
  String get playerNext => 'Video siguiente';

  @override
  String get playerPlaybackPosition => 'Posición de reproducción';

  @override
  String get playerPlaybackSpeed => 'Velocidad de reproducción';

  @override
  String get playerLoading => 'Cargando video…';

  @override
  String get playerErrorTitle => 'No se pudo reproducir este video';

  @override
  String get playerErrorDescription =>
      'Comprueba el archivo o la conexión y vuelve a intentarlo.';

  @override
  String get playerRetry => 'Reintentar';

  @override
  String playerTrackPosition(int current, int total, String name) {
    return '$current de $total: $name';
  }

  @override
  String get playerMissingMediaTitle => 'El archivo ya no está disponible';

  @override
  String get playerMissingMediaDescription =>
      'Este archivo ya no está disponible. Vuelve a la lista para quitarlo o elige otro.';

  @override
  String get playerReturnToPlaylist => 'Volver a la lista';

  @override
  String get playerPictureInPictureFailed =>
      'La imagen en imagen no está disponible ahora.';

  @override
  String playerBrightness(int value) {
    return 'Brillo: $value%';
  }

  @override
  String playerVolume(int value) {
    return 'Volumen: $value%';
  }

  @override
  String get batchMediaSheetLabel =>
      'Seleccionar varios elementos multimedia para descargar';

  @override
  String batchMediaFound(int count) {
    return '$count elementos multimedia encontrados';
  }

  @override
  String get batchSelectAll => 'Seleccionar todo';

  @override
  String get batchDeselectAll => 'Deseleccionar todo';

  @override
  String get batchEmptyState =>
      'No se encontró contenido multimedia en esta página';

  @override
  String batchDownloadSelected(int count) {
    return 'Descargar ($count)';
  }

  @override
  String get batchScanError => 'No se pudo analizar esta página.';

  @override
  String get batchScanRetry => 'Reintentar';

  @override
  String get batchScanClose => 'Cerrar';

  @override
  String get batchScanStale =>
      'La página cambió durante el análisis. Analiza de nuevo.';

  @override
  String get batchRescan => 'Analizar de nuevo';

  @override
  String batchQueueQueued(int count) {
    return 'Se añadieron $count elementos a la cola.';
  }

  @override
  String batchQueueSummary(int accepted, int failed) {
    return 'En cola: $accepted; errores: $failed.';
  }

  @override
  String get batchQueueRetry => 'Reintentar errores';

  @override
  String get batchViewProgress => 'Ver progreso';

  @override
  String get batchDone => 'Listo';

  @override
  String get filesSearchAction => 'Buscar archivos';

  @override
  String get filesSearchHint => 'Buscar archivos de la biblioteca...';

  @override
  String get filesSortTooltip => 'Ordenar archivos';

  @override
  String get filesSortNewest => 'Más recientes';

  @override
  String get filesSortOldest => 'Más antiguos';

  @override
  String get filesSortName => 'Nombre (A–Z)';

  @override
  String get filesSortSize => 'Mayor tamaño';

  @override
  String get filesSelectAction => 'Seleccionar';

  @override
  String get filesSelectAllAction => 'Seleccionar todo';

  @override
  String filesSelectedCount(int count) {
    return '$count seleccionados';
  }

  @override
  String filesBulkDeleteTitle(int count) {
    return '¿Eliminar $count archivos?';
  }

  @override
  String filesBulkDeleteConfirmation(int count) {
    return 'Esto elimina permanentemente $count archivos seleccionados de este dispositivo.';
  }

  @override
  String filesBulkMoveTitle(int count) {
    return '¿Mover $count archivos a la bóveda?';
  }

  @override
  String filesBulkDeletedCount(int count) {
    return 'Se eliminaron $count archivo(s).';
  }

  @override
  String filesBulkMovedCount(int count) {
    return 'Se movieron $count archivo(s) a la bóveda.';
  }

  @override
  String get filesActionViewImage => 'Ver imagen';

  @override
  String get downloadsConverting => 'Convirtiendo a MP3…';

  @override
  String downloadsConvertingProgress(int progress) {
    return 'Convirtiendo a MP3 ($progress%)…';
  }

  @override
  String get downloadsPublishing => 'Guardando en el dispositivo…';

  @override
  String get downloadsClearCompletedAction => 'Limpiar completadas';

  @override
  String downloadsClearedCompletedMessage(int count) {
    return 'Se limpiaron $count registro(s) completado(s).';
  }

  @override
  String get deviceMediaAllAlbums => 'Todos los videos';

  @override
  String get deviceMediaAlbumLabel => 'Álbum';

  @override
  String get deviceMediaRefresh => 'Actualizar';

  @override
  String get browserBookmarksSearchHint => 'Buscar marcadores...';

  @override
  String get browserBookmarksNoMatches =>
      'Ningún marcador coincide con tu búsqueda.';

  @override
  String get browserStartPageBookmarkBlocked =>
      'Abre una página web antes de guardar un marcador.';

  @override
  String get settingsRateAppTitle => 'Calificar VidKit';

  @override
  String get settingsRateAppSubtitle => 'Comparte tu opinión en la tienda';

  @override
  String get downloadsNotificationDownloadingTitle => 'Descargando video';

  @override
  String downloadsNotificationProcessing(String title) {
    return '$title (Procesando)';
  }

  @override
  String get downloadsStoragePermissionRequired =>
      'Se requiere permiso de almacenamiento para guardar en carpetas públicas';

  @override
  String get downloadsNetworkInterrupted => 'Conexión de red interrumpida';

  @override
  String get downloadsInterruptedTapRetry =>
      'Interrumpida — toca para reintentar';

  @override
  String get downloadsNotificationInterruptedTitle => 'Descarga interrumpida';

  @override
  String downloadsNotificationInterruptedBody(String title) {
    return '\"$title\" está incompleto. Toca para reintentar.';
  }

  @override
  String downloadsCompletionError(String error) {
    return 'No se pudo finalizar la descarga: $error';
  }

  @override
  String downloadsInterruptedError(String error) {
    return 'Descarga interrumpida: $error';
  }

  @override
  String get downloadsFileNotFoundError =>
      'No se encontró el archivo descargado';

  @override
  String downloadsPersistConversionError(String error) {
    return 'No se pudo guardar el estado de conversión: $error';
  }

  @override
  String get downloadsConversionFailed =>
      'No se pudo convertir el archivo descargado a MP3';

  @override
  String downloadsPersistPublishError(String error) {
    return 'No se pudo guardar el estado del archivo: $error';
  }

  @override
  String downloadsVerifyFileError(String error) {
    return 'No se pudo verificar el archivo guardado: $error';
  }

  @override
  String downloadsPrepareDestinationError(String error) {
    return 'No se pudo preparar la ubicación de guardado: $error';
  }

  @override
  String downloadsSaveToDeviceError(String error) {
    return 'No se pudo guardar el archivo en el dispositivo: $error';
  }

  @override
  String downloadsPersistCompleteError(String error) {
    return 'No se pudo guardar el estado completado: $error';
  }

  @override
  String get downloadsNotificationCompletedTitle => 'Descarga completada';

  @override
  String downloadsRecoverConversionError(String error) {
    return 'No se pudo reanudar la conversión: $error';
  }

  @override
  String get downloadsSaveFailedTapRetry =>
      'Error al guardar — toca para reintentar';

  @override
  String get downloadsNotificationSaveFailedTitle =>
      'No se pudo guardar la descarga';

  @override
  String downloadsDiscardError(String error) {
    return 'No se pudo descartar la descarga: $error';
  }

  @override
  String get guideMockupBrowserTitle => 'Navegador VidKit';

  @override
  String get guideMockupVideoSites => 'Sitios de video';

  @override
  String get shieldsPanelTitle => 'Escudos VidKit';

  @override
  String get shieldsGlobalSubtitle => 'Protección global del navegador';

  @override
  String get shieldsStatusUp => 'Escudos ACTIVADOS';

  @override
  String get shieldsStatusDown => 'Escudos DESACTIVADOS';

  @override
  String get shieldsBlockedThisPage => 'En esta página';

  @override
  String get shieldsBlockedTotal => 'Total bloqueado';

  @override
  String get shieldsProtectionLevelLabel => 'Nivel de bloqueo';

  @override
  String get shieldsLevelStandard => 'Estándar';

  @override
  String get shieldsLevelStandardDesc =>
      'Bloquea anuncios, rastreadores conocidos y ventanas emergentes sin romper sitios.';

  @override
  String get shieldsLevelAggressive => 'Agresivo';

  @override
  String get shieldsLevelAggressiveDesc =>
      'Añade bloqueo estricto de analítica de terceros y desbloqueo de desplazamiento.';

  @override
  String get shieldsPopupsTitle => 'Bloquear ventanas emergentes';

  @override
  String get shieldsPopupsDesc =>
      'Evitar ventanas emergentes no deseadas en este sitio';

  @override
  String get shieldsTrackingParamsTitle => 'Eliminar parámetros de rastreo';

  @override
  String get shieldsTrackingParamsDesc =>
      'Quita utm_*, fbclid y gclid de los enlaces antes de cargar';

  @override
  String get shieldsFingerprintTitle => 'Protección de huella y GPC';

  @override
  String get shieldsFingerprintDesc =>
      'Envía Global Privacy Control y oculta señales de canvas y hardware';

  @override
  String shieldsFilterListsStatus(int domains, int cosmetics) {
    return '$domains dominios · $cosmetics reglas estéticas';
  }

  @override
  String get shieldsUpdateFiltersAction => 'Actualizar filtros';

  @override
  String get shieldsUpdateFiltersSuccess => 'Listas de filtros actualizadas';

  @override
  String get shieldsUpdateFiltersFailed =>
      'No se pudieron actualizar los filtros';

  @override
  String get filesFilterImage => 'Imágenes';

  @override
  String get filesFilterImageName => 'imagen';

  @override
  String get downloadsOpenLibraryAction => 'Abrir biblioteca';

  @override
  String get settingsSaveLocationResetTooltip =>
      'Restablecer carpeta predeterminada';

  @override
  String get settingsSaveLocationResetSuccess =>
      'Se restableció la ubicación de guardado predeterminada';
}
