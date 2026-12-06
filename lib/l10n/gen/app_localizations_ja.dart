// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'QRスキャナー';

  @override
  String get cameraNoPermission =>
      'カメラにアクセスできません。\nアプリの設定で許可するか、ギャラリーから写真を開いてください。';

  @override
  String get cameraUnavailable => 'カメラを使用できません。';

  @override
  String get retry => '再試行';

  @override
  String get history => '履歴';

  @override
  String get openPhoto => '写真を開く';

  @override
  String get galleryLoadError => '画像を開けませんでした';

  @override
  String get galleryNoCode => '画像にQRコードが見つかりません';

  @override
  String galleryPickCode(int count) {
    return '$count件のコードが見つかりました。使うコードをタップしてください';
  }

  @override
  String get historyClearTitle => '履歴を消去しますか？';

  @override
  String get historyClearBody => 'スキャンしたすべてのコードが削除されます。';

  @override
  String get cancel => 'キャンセル';

  @override
  String get clear => '消去';

  @override
  String get historyEntryDeleted => '削除しました';

  @override
  String get undo => '元に戻す';

  @override
  String get historyClearTooltip => '履歴を消去';

  @override
  String get historyEmpty => '履歴はありません';

  @override
  String get historyEmptyHint => 'スキャンしたコードがここに表示されます';

  @override
  String todayAt(String time) {
    return '今日 $time';
  }

  @override
  String yesterdayAt(String time) {
    return '昨日 $time';
  }

  @override
  String get sourceText => '元のテキスト';

  @override
  String get copy => 'コピー';

  @override
  String get copied => 'コピーしました';

  @override
  String get share => '共有';

  @override
  String get open => '開く';

  @override
  String openIn(String app) {
    return '$appで開く';
  }

  @override
  String get openInApp => 'アプリで開く';

  @override
  String get connect => '接続';

  @override
  String get copyPassword => 'パスワードをコピー';

  @override
  String get addContact => '連絡先に追加';

  @override
  String get call => '電話をかける';

  @override
  String get sendEmail => 'メールを送信';

  @override
  String get writeSms => 'SMSを作成';

  @override
  String get sendSms => 'SMSを送信';

  @override
  String get openMap => '地図で開く';

  @override
  String get addToCalendar => 'カレンダーに追加';

  @override
  String get openFailedTitle => '開けませんでした';

  @override
  String appNotInstalled(String app) {
    return '$appがインストールされていません。';
  }

  @override
  String get noAppForLink => 'このリンクを開けるアプリが見つかりません。';

  @override
  String get close => '閉じる';

  @override
  String get openInBrowser => 'ブラウザで開く';

  @override
  String get install => 'インストール';

  @override
  String get noAppForAction => 'この操作に対応するアプリが見つかりません';

  @override
  String get actionFailed => '操作を実行できませんでした';

  @override
  String get typeUrl => 'リンク';

  @override
  String get typeAppLink => 'アプリのリンク';

  @override
  String get typeWifi => 'Wi-Fiネットワーク';

  @override
  String get typeContact => '連絡先';

  @override
  String get typePhone => '電話';

  @override
  String get typeSms => 'SMS';

  @override
  String get typeEmail => 'メール';

  @override
  String get typeGeo => '位置情報';

  @override
  String get typeEvent => '予定';

  @override
  String get typeText => 'テキスト';

  @override
  String get fieldUrl => 'アドレス';

  @override
  String get fieldAddress => '住所';

  @override
  String get fieldNetwork => 'ネットワーク';

  @override
  String get fieldSecurity => 'セキュリティ';

  @override
  String get securityOpen => 'パスワードなし';

  @override
  String get fieldPassword => 'パスワード';

  @override
  String get fieldHidden => '非公開ネットワーク';

  @override
  String get yes => 'はい';

  @override
  String get fieldName => '名前';

  @override
  String get fieldOrganization => '組織';

  @override
  String get fieldJobTitle => '役職';

  @override
  String get fieldPhone => '電話';

  @override
  String get fieldEmail => 'メール';

  @override
  String get fieldWebsite => 'ウェブサイト';

  @override
  String get fieldNote => 'メモ';

  @override
  String get fieldNumber => '番号';

  @override
  String get fieldMessage => '本文';

  @override
  String get fieldTo => '宛先';

  @override
  String get fieldSubject => '件名';

  @override
  String get fieldCoordinates => '座標';

  @override
  String get fieldPlace => '場所';

  @override
  String get fieldTitle => 'タイトル';

  @override
  String get fieldStart => '開始';

  @override
  String get fieldEnd => '終了';

  @override
  String get fieldDescription => '説明';

  @override
  String get appYandexMaps => 'Yandexマップ';

  @override
  String get appYandexNavi => 'Yandexナビ';

  @override
  String get appBitcoin => 'ビットコイン決済';

  @override
  String get appEthereum => 'イーサリアム決済';

  @override
  String get appTorrent => 'トレント';

  @override
  String get appOtp => '2段階認証キー';

  @override
  String get appSip => 'SIP通話';
}
