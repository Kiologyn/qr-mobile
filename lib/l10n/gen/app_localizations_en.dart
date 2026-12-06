// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'QR Scanner';

  @override
  String get cameraNoPermission =>
      'No camera access.\nAllow it in the app settings or open a photo from the gallery.';

  @override
  String get cameraUnavailable => 'Camera is unavailable.';

  @override
  String get retry => 'Retry';

  @override
  String get history => 'History';

  @override
  String get openPhoto => 'Open photo';

  @override
  String get galleryLoadError => 'Couldn\'t open the image';

  @override
  String get galleryNoCode => 'No QR code found in the image';

  @override
  String galleryPickCode(int count) {
    return 'Codes found: $count. Tap the one you need';
  }

  @override
  String get historyClearTitle => 'Clear history?';

  @override
  String get historyClearBody => 'All scanned codes will be deleted.';

  @override
  String get cancel => 'Cancel';

  @override
  String get clear => 'Clear';

  @override
  String get historyEntryDeleted => 'Entry deleted';

  @override
  String get undo => 'Undo';

  @override
  String get historyClearTooltip => 'Clear history';

  @override
  String get historyEmpty => 'History is empty';

  @override
  String get historyEmptyHint => 'Scanned codes will appear here';

  @override
  String todayAt(String time) {
    return 'Today, $time';
  }

  @override
  String yesterdayAt(String time) {
    return 'Yesterday, $time';
  }

  @override
  String get sourceText => 'Source text';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get share => 'Share';

  @override
  String get open => 'Open';

  @override
  String openIn(String app) {
    return 'Open in $app';
  }

  @override
  String get openInApp => 'Open in app';

  @override
  String get connect => 'Connect';

  @override
  String get copyPassword => 'Copy password';

  @override
  String get addContact => 'Add to contacts';

  @override
  String get call => 'Call';

  @override
  String get sendEmail => 'Send email';

  @override
  String get writeSms => 'Write SMS';

  @override
  String get sendSms => 'Send SMS';

  @override
  String get openMap => 'Open in Maps';

  @override
  String get addToCalendar => 'Add to calendar';

  @override
  String get openFailedTitle => 'Couldn\'t open';

  @override
  String appNotInstalled(String app) {
    return '$app is not installed.';
  }

  @override
  String get noAppForLink => 'No app found that can open this link.';

  @override
  String get close => 'Close';

  @override
  String get openInBrowser => 'Open in browser';

  @override
  String get install => 'Install';

  @override
  String get noAppForAction => 'No app found for this action';

  @override
  String get actionFailed => 'Couldn\'t complete the action';

  @override
  String get typeUrl => 'Link';

  @override
  String get typeAppLink => 'App link';

  @override
  String get typeWifi => 'Wi-Fi network';

  @override
  String get typeContact => 'Contact';

  @override
  String get typePhone => 'Phone';

  @override
  String get typeSms => 'SMS';

  @override
  String get typeEmail => 'Email';

  @override
  String get typeGeo => 'Location';

  @override
  String get typeEvent => 'Event';

  @override
  String get typeText => 'Text';

  @override
  String get fieldUrl => 'Address';

  @override
  String get fieldAddress => 'Address';

  @override
  String get fieldNetwork => 'Network';

  @override
  String get fieldSecurity => 'Security';

  @override
  String get securityOpen => 'No password';

  @override
  String get fieldPassword => 'Password';

  @override
  String get fieldHidden => 'Hidden network';

  @override
  String get yes => 'Yes';

  @override
  String get fieldName => 'Name';

  @override
  String get fieldOrganization => 'Organization';

  @override
  String get fieldJobTitle => 'Job title';

  @override
  String get fieldPhone => 'Phone';

  @override
  String get fieldEmail => 'Email';

  @override
  String get fieldWebsite => 'Website';

  @override
  String get fieldNote => 'Note';

  @override
  String get fieldNumber => 'Number';

  @override
  String get fieldMessage => 'Message';

  @override
  String get fieldTo => 'To';

  @override
  String get fieldSubject => 'Subject';

  @override
  String get fieldCoordinates => 'Coordinates';

  @override
  String get fieldPlace => 'Place';

  @override
  String get fieldTitle => 'Title';

  @override
  String get fieldStart => 'Start';

  @override
  String get fieldEnd => 'End';

  @override
  String get fieldDescription => 'Description';

  @override
  String get appYandexMaps => 'Yandex Maps';

  @override
  String get appYandexNavi => 'Yandex Navigator';

  @override
  String get appBitcoin => 'Bitcoin payment';

  @override
  String get appEthereum => 'Ethereum payment';

  @override
  String get appTorrent => 'Torrent';

  @override
  String get appOtp => 'Two-factor authentication key';

  @override
  String get appSip => 'SIP call';
}
