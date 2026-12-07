package io.github.kiologyn.qr_mobile

import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/**
 * Плитка «Сканер QR» в шторке быстрых настроек: открывает приложение сразу
 * на экране камеры. На заблокированном телефоне система сама просит
 * разблокировку и после неё открывает приложение (startActivityAndCollapse
 * запускает активность через SystemUI с подъёмом блокировки).
 *
 * Не unlockAndRun: его колбэк срабатывает уже после закрытия шторки, когда
 * запуск активности из сервиса считается запуском из фона, и на Android 14+
 * (и HyperOS) приложение после разблокировки не открывалось.
 *
 * Долгое нажатие на плитку открывает MainActivity по
 * ACTION_QS_TILE_PREFERENCES (фильтр в манифесте) вместо «О приложении».
 */
class ScanTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        qsTile?.apply {
            state = Tile.STATE_INACTIVE
            label = getString(R.string.tile_label)
            updateTile()
        }
    }

    override fun onClick() {
        super.onClick()
        openScanner()
    }

    @SuppressLint("StartActivityAndCollapseDeprecated")
    private fun openScanner() {
        val intent = Intent(this, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra(MainActivity.EXTRA_OPEN_SCANNER, true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val pending = PendingIntent.getActivity(
                this,
                0,
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            startActivityAndCollapse(pending)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }
}
