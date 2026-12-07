package io.github.kiologyn.qr_mobile

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.wifi.WifiNetworkSuggestion
import android.os.Build
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.provider.Settings
import android.service.quicksettings.TileService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Системные экраны, которые открываются интентами без лишних разрешений:
 * добавление Wi-Fi, контакта и события календаря. Плюс сигнал во Flutter,
 * когда приложение уже открыто, а пользователь нажал плитку в шторке.
 */
class MainActivity : FlutterActivity() {
    companion object {
        const val EXTRA_OPEN_SCANNER = "open_scanner"
    }

    private var channel: MethodChannel? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.getBooleanExtra(EXTRA_OPEN_SCANNER, false) ||
            intent.action == TileService.ACTION_QS_TILE_PREFERENCES
        ) {
            // Закрыть форму, фото или историю и вернуться к камере.
            channel?.invokeMethod("openScanner", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qr_mobile/intents")
        channel!!.setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "addWifi" -> result.success(addWifi(call))
                        "insertContact" -> result.success(insertContact(call))
                        "insertEvent" -> result.success(insertEvent(call))
                        else -> result.notImplemented()
                    }
                } catch (e: ActivityNotFoundException) {
                    result.success(false)
                } catch (e: Exception) {
                    result.error("intent_failed", e.message, null)
                }
            }
    }

    private fun addWifi(call: MethodCall): Boolean {
        val ssid = call.argument<String>("ssid") ?: return false
        val password = call.argument<String>("password")
        val security = call.argument<String>("security") ?: "wpa"
        val hidden = call.argument<Boolean>("hidden") ?: false

        // Android 11+: системный диалог «Сохранить сеть?».
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && security != "wep") {
            val builder = WifiNetworkSuggestion.Builder().setSsid(ssid).setIsHiddenSsid(hidden)
            if (!password.isNullOrEmpty()) {
                when (security) {
                    "wpa3" -> builder.setWpa3Passphrase(password)
                    else -> builder.setWpa2Passphrase(password)
                }
            }
            val intent = Intent(Settings.ACTION_WIFI_ADD_NETWORKS).putParcelableArrayListExtra(
                Settings.EXTRA_WIFI_NETWORK_LIST,
                arrayListOf(builder.build()),
            )
            startActivity(intent)
            return true
        }
        // Старые версии и WEP: открываем настройки Wi-Fi, пароль пользователь вставит сам.
        startActivity(Intent(Settings.ACTION_WIFI_SETTINGS))
        return false
    }

    private fun insertContact(call: MethodCall): Boolean {
        val intent = Intent(ContactsContract.Intents.Insert.ACTION).apply {
            type = ContactsContract.RawContacts.CONTENT_TYPE
            call.argument<String>("name")?.let { putExtra(ContactsContract.Intents.Insert.NAME, it) }
            call.argument<String>("organization")?.let { putExtra(ContactsContract.Intents.Insert.COMPANY, it) }
            call.argument<String>("title")?.let { putExtra(ContactsContract.Intents.Insert.JOB_TITLE, it) }
            call.argument<String>("address")?.let { putExtra(ContactsContract.Intents.Insert.POSTAL, it) }
            call.argument<String>("note")?.let { putExtra(ContactsContract.Intents.Insert.NOTES, it) }
            val phones = call.argument<List<String>>("phones").orEmpty()
            phones.getOrNull(0)?.let { putExtra(ContactsContract.Intents.Insert.PHONE, it) }
            phones.getOrNull(1)?.let { putExtra(ContactsContract.Intents.Insert.SECONDARY_PHONE, it) }
            phones.getOrNull(2)?.let { putExtra(ContactsContract.Intents.Insert.TERTIARY_PHONE, it) }
            val emails = call.argument<List<String>>("emails").orEmpty()
            emails.getOrNull(0)?.let { putExtra(ContactsContract.Intents.Insert.EMAIL, it) }
            emails.getOrNull(1)?.let { putExtra(ContactsContract.Intents.Insert.SECONDARY_EMAIL, it) }
            emails.getOrNull(2)?.let { putExtra(ContactsContract.Intents.Insert.TERTIARY_EMAIL, it) }
        }
        startActivity(intent)
        return true
    }

    private fun insertEvent(call: MethodCall): Boolean {
        val intent = Intent(Intent.ACTION_INSERT).apply {
            data = CalendarContract.Events.CONTENT_URI
            call.argument<String>("title")?.let { putExtra(CalendarContract.Events.TITLE, it) }
            call.argument<String>("location")?.let { putExtra(CalendarContract.Events.EVENT_LOCATION, it) }
            call.argument<String>("description")?.let { putExtra(CalendarContract.Events.DESCRIPTION, it) }
            call.argument<Number>("begin")?.let {
                putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, it.toLong())
            }
            call.argument<Number>("end")?.let {
                putExtra(CalendarContract.EXTRA_EVENT_END_TIME, it.toLong())
            }
            putExtra(CalendarContract.EXTRA_EVENT_ALL_DAY, call.argument<Boolean>("allDay") ?: false)
        }
        startActivity(intent)
        return true
    }
}
