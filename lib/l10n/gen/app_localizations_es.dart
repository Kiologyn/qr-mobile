// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Escáner QR';

  @override
  String get cameraNoPermission =>
      'Sin acceso a la cámara.\nPermítelo en los ajustes de la app o abre una foto de la galería.';

  @override
  String get cameraUnavailable => 'La cámara no está disponible.';

  @override
  String get retry => 'Reintentar';

  @override
  String get history => 'Historial';

  @override
  String get openPhoto => 'Abrir foto';

  @override
  String get galleryLoadError => 'No se pudo abrir la imagen';

  @override
  String get galleryNoCode => 'No se encontró ningún código QR en la imagen';

  @override
  String galleryPickCode(int count) {
    return 'Códigos encontrados: $count. Toca el que necesites';
  }

  @override
  String get historyClearTitle => '¿Borrar el historial?';

  @override
  String get historyClearBody => 'Se eliminarán todos los códigos escaneados.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get clear => 'Borrar';

  @override
  String get historyEntryDeleted => 'Entrada eliminada';

  @override
  String get undo => 'Deshacer';

  @override
  String get historyClearTooltip => 'Borrar historial';

  @override
  String get historyEmpty => 'El historial está vacío';

  @override
  String get historyEmptyHint => 'Aquí aparecerán los códigos escaneados';

  @override
  String todayAt(String time) {
    return 'Hoy, $time';
  }

  @override
  String yesterdayAt(String time) {
    return 'Ayer, $time';
  }

  @override
  String get sourceText => 'Texto original';

  @override
  String get copy => 'Copiar';

  @override
  String get copied => 'Copiado';

  @override
  String get share => 'Compartir';

  @override
  String get open => 'Abrir';

  @override
  String openIn(String app) {
    return 'Abrir en $app';
  }

  @override
  String get openInApp => 'Abrir en la app';

  @override
  String get connect => 'Conectar';

  @override
  String get copyPassword => 'Copiar contraseña';

  @override
  String get addContact => 'Añadir a contactos';

  @override
  String get call => 'Llamar';

  @override
  String get sendEmail => 'Enviar correo';

  @override
  String get writeSms => 'Escribir SMS';

  @override
  String get sendSms => 'Enviar SMS';

  @override
  String get openMap => 'Abrir en el mapa';

  @override
  String get addToCalendar => 'Añadir al calendario';

  @override
  String get openFailedTitle => 'No se pudo abrir';

  @override
  String appNotInstalled(String app) {
    return 'La app $app no está instalada.';
  }

  @override
  String get noAppForLink =>
      'No se encontró ninguna app que pueda abrir este enlace.';

  @override
  String get close => 'Cerrar';

  @override
  String get openInBrowser => 'Abrir en el navegador';

  @override
  String get install => 'Instalar';

  @override
  String get noAppForAction => 'No se encontró ninguna app para esta acción';

  @override
  String get actionFailed => 'No se pudo completar la acción';

  @override
  String get typeUrl => 'Enlace';

  @override
  String get typeAppLink => 'Enlace de app';

  @override
  String get typeWifi => 'Red Wi-Fi';

  @override
  String get typeContact => 'Contacto';

  @override
  String get typePhone => 'Teléfono';

  @override
  String get typeSms => 'SMS';

  @override
  String get typeEmail => 'Correo electrónico';

  @override
  String get typeGeo => 'Ubicación';

  @override
  String get typeEvent => 'Evento';

  @override
  String get typeText => 'Texto';

  @override
  String get fieldUrl => 'Dirección';

  @override
  String get fieldAddress => 'Dirección';

  @override
  String get fieldNetwork => 'Red';

  @override
  String get fieldSecurity => 'Seguridad';

  @override
  String get securityOpen => 'Sin contraseña';

  @override
  String get fieldPassword => 'Contraseña';

  @override
  String get fieldHidden => 'Red oculta';

  @override
  String get yes => 'Sí';

  @override
  String get fieldName => 'Nombre';

  @override
  String get fieldOrganization => 'Organización';

  @override
  String get fieldJobTitle => 'Cargo';

  @override
  String get fieldPhone => 'Teléfono';

  @override
  String get fieldEmail => 'Correo';

  @override
  String get fieldWebsite => 'Sitio web';

  @override
  String get fieldNote => 'Nota';

  @override
  String get fieldNumber => 'Número';

  @override
  String get fieldMessage => 'Mensaje';

  @override
  String get fieldTo => 'Para';

  @override
  String get fieldSubject => 'Asunto';

  @override
  String get fieldCoordinates => 'Coordenadas';

  @override
  String get fieldPlace => 'Lugar';

  @override
  String get fieldTitle => 'Título';

  @override
  String get fieldStart => 'Inicio';

  @override
  String get fieldEnd => 'Fin';

  @override
  String get fieldDescription => 'Descripción';

  @override
  String get appYandexMaps => 'Yandex Maps';

  @override
  String get appYandexNavi => 'Yandex Navigator';

  @override
  String get appBitcoin => 'Pago en Bitcoin';

  @override
  String get appEthereum => 'Pago en Ethereum';

  @override
  String get appTorrent => 'Torrent';

  @override
  String get appOtp => 'Clave de verificación en dos pasos';

  @override
  String get appSip => 'Llamada SIP';
}
