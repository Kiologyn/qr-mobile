# QR Scanner

A simple QR code scanner for Android. Point the camera at a code and it locks onto it by itself; then
it shows what's inside and offers the right action: join the Wi-Fi network, open the link in its app,
save the contact, add the event to the calendar. It also finds codes on photos and screenshots.

No ads, no account, no tracking. The app has no internet access of its own: codes are read on the phone,
and the history stays on it.

<p>
  <img src="docs/gallery.png" alt="A photo with three QR codes, each one framed" width="200">
  <img src="docs/wifi.png" alt="A scanned Wi-Fi code: network, security, password and a Connect button" width="200">
  <img src="docs/app-link.png" alt="A Telegram link when Telegram is not installed: open in browser or install" width="200">
  <img src="docs/history.png" alt="The history of scanned codes" width="200">
</p>

## Download

Get `qr-scanner-<version>.apk` from the [latest release](https://github.com/Kiologyn/qr-mobile/releases/latest)
and open it on the phone. Android will ask to allow installing apps from your browser or file manager the
first time. Newer releases install over the old one and keep the history.

Android 6.0 or newer. There is no iPhone download yet.

## What it does

- **Locks onto the code.** The frame follows the code nearest to the center of the screen and opens it
  after a moment, so it doesn't grab a neighbor by mistake when there are several codes in view.
- **Photos and screenshots.** Open a picture from the gallery; if it has several codes, each one gets a
  frame and you tap the one you need.
- **The right action for the content:**

  | Code | What you can do |
  | --- | --- |
  | Link | Open, copy, share |
  | Wi-Fi | Connect, copy the password |
  | Contact (vCard, MECARD) | Add to contacts |
  | Phone, SMS, email | Call, write a message or an email |
  | Location | Open in maps |
  | Calendar event | Add to the calendar |
  | App link (Telegram, Viber, WhatsApp, Zoom, Spotify…) | Open in the app; if it isn't installed, open the web version or install it |
  | Anything else | Shown as text, ready to copy |

  The original text of any code is always one tap away.
- **History.** The history button at the bottom left keeps the codes you scanned. Swipe one away to
  delete it.
- **Quick Settings tile.** Add *Scan QR* to the Quick Settings panel (pull down the notification shade →
  edit) to open the scanner from anywhere. On the lock screen it asks to unlock first.
- **Safe with odd links.** Links that could run code or reach your files are shown as text and never
  opened.
- **Your language and theme.** English, Russian, Spanish, Chinese and Japanese, light and dark, following
  the system settings. On Android 13 and newer you can pick the app's language separately in the
  system settings.

## Permissions

- **Camera:** to scan. Without it you can still open codes from photos.
- **Photos:** only the picture you pick, through the system picker.

