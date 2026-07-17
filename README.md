# MKGW3 Flutter

Flutter configuration and management app for the **MKGW3** Bluetooth Wi‑Fi gateway.  
Provision gateways over **BLE**, manage them remotely over **MQTT**, and configure nearby Beacons through the gateway’s BLE downlink.

This project is a Flutter rewrite aligned with the native Android app [MKGW3_Android](https://github.com/MKScannerPro/POE_Gateway_MKGW3_Android).

---

## Features

- **APP MQTT connection** — broker host/port, client ID, credentials, QoS, topics, TLS/certificate modes
- **BLE provisioning** — scan Service Data `0xAA0F` (`0x00` V1 / `0x01` V2), set MQTT/Wi‑Fi/NTP/scanner params, exit config mode
- **Remote gateway management** — scan control, live beacon list, filters, upload options, system settings, OTA
- **Beacon downlink** — connect to Nearby Beacons via the gateway and configure by product type:
  - Other (raw GATT)
  - BXP-B-D / BXP-B-CR / BXP-C / BXP-D / BXP-T / BXP-S
  - MK PIR / MK TOF

---

## Architecture

```
┌────────────┐   MQTT (APP)    ┌──────────────┐  MQTT (device)  ┌────────────┐
│  MKGW3 APP │◄───────────────►│  MQTT Broker │◄────────────────►│   MKGW3    │
└─────┬──────┘                 └──────────────┘                  └─────┬──────┘
      │ BLE provisioning                                               │ BLE scan
      └───────────────────────► MKGW3 gateway ◄────────────────────────┘
                                                                      │
                                                               Nearby Beacons
                                                         (downlink config after
                                                          MQTT BLE connect)
```

**Typical flow**

1. Configure and connect **APP MQTT** (home → settings).
2. Put the gateway into config mode (long-press device button), **scan & provision** over BLE.
3. Gateway reboots, joins the network, and goes **online** via MQTT.
4. Open **device detail** for remote settings, filters, OTA, and BLE manager.
5. Connect to a Beacon through the gateway and open the type-specific config hub.

---

## Project Structure

| Path | Description |
|------|-------------|
| `lib/main.dart` | App entry, theme, splash routing |
| `lib/ble/` | BLE client, protocol codec (`0xED`/`0xEE`), params keys, permissions |
| `lib/mqtt/` | MQTT client, config, message envelope, `msg_id` map, device API |
| `lib/services/app_controller.dart` | Device list, MQTT lifecycle, message fan-out |
| `lib/storage/` | Local prefs for APP MQTT config and saved gateways |
| `lib/models/` | `GatewayDevice`, scan / beacon models |
| `lib/ui/pages/add/` | BLE provisioning wizard (network, MQTT, NTP, scan & upload, …) |
| `lib/ui/pages/detail/` | Remote device detail, filters, settings, OTA |
| `lib/ui/pages/detail/beacon/` | Beacon connect, product hubs, DFU, streams |
| `android/` / `ios/` | Platform projects, permissions, BLE/MQTT Info.plist keys |

---

## Requirements

- Flutter SDK compatible with `environment.sdk: ^3.12.0` in `pubspec.yaml`
- Physical device recommended (BLE + access to MQTT broker)
- MQTT broker reachable from both phone and gateway

### Platform permissions

**Android**

- Bluetooth scan / connect
- Location (required for BLE scan on many versions)
- Internet / network state

**iOS** (`ios/Runner/Info.plist`)

- Bluetooth (`NSBluetoothAlwaysUsageDescription`)
- Location when in use (BLE scan)
- Local network (`NSLocalNetworkUsageDescription` + `NSBonjourServices` for MQTT/`mqtt_client`)
- `permission_handler` macros in `ios/Podfile`: `PERMISSION_BLUETOOTH`, `PERMISSION_LOCATION`

On launch, `SplashPage` requests Bluetooth and location before entering the home screen.

---

## Getting Started

```bash
# From repository root
flutter pub get

# iOS (first time / after Podfile changes)
cd ios && pod install && cd ..

# Run on a connected device
flutter run
```

1. Open **Settings for APP** and connect to your MQTT broker.
2. Tap **+** → scan for the gateway in config mode.
3. Complete provisioning (password → network → MQTT → … → exit config).
4. When the gateway is online on the home list, open **Device Detail**.

---

## Business Modules

### 1. APP MQTT settings

`AppMqttSettingsPage` — host, port, client ID, username/password, clean session, QoS, keepalive, subscribe/publish topics, connect mode (TCP / CA signed / CA file / self-signed).

- Certificate modes use **local file pick**, not URL text fields.
- Save & Connect reconnects the APP MQTT client.

### 2. BLE provisioning

Entry: `DeviceScannerPage` → password → `DeviceConfigPage`.

| Page | Role |
|------|------|
| Network Settings V1 / V2 | Wi‑Fi / Ethernet, DHCP, certificates |
| MQTT Settings | Device-side MQTT (includes LWT when enabled) |
| NTP Settings | Time sync |
| Scanner Filter / Scan & Upload | RSSI, MAC, ADV name, report interval |
| Advertise iBeacon / Adv Settings | Optional advertising |
| Device Info | Model / firmware via BLE |

BLE frames use header `0xED` (short) / `0xEE` (long). Param keys live in `lib/ble/mkgw3_params_key.dart`.

**Scan & Upload notes (BLE)**

- RSSI is a **signed** byte (e.g. `0xD5` → −43 dBm).
- Report interval is a **4-byte** big-endian integer (0–86400).
- MAC / ADV name filters are written after validation (hex length even for MAC).

### 3. Remote device detail (MQTT)

`DeviceDetailPage` and related pages under `lib/ui/pages/detail/`.

- Scan enable / disable and live beacon stream (`NOTIFY` 3070)
- **Scanner & Upload Option** — RSSI, MAC, ADV name, relationship, PHY, upload options, duplicate filter, type filters; V2 extras (scan mode, data parsing, upload interval)
- **Device Setting** — LED, time/NTP, info, report interval, timeouts, modify MQTT/network, reboot, factory reset, rename
- **OTA** — WIFI / Bluetooth firmware; loading stays until notify `3007` / `3016` (or 100 s timeout). Config echo `1006`/`1015` alone does not finish OTA.

`MqttDeviceApi` publishes to the device receive topic and waits for a matching `msg_id` response (default timeout 30 s; OTA uses a longer wait for result notifies).

### 4. Beacon management (downlink)

`BleManagerPage` / connected-list entry → product type → password (except Other) → MQTT connect with type-specific `msg_id`.

| Type | Hub / notes |
|------|-------------|
| Other | GATT service/characteristic browse |
| BXP-B-D / B-CR / C / D / T / S | `BeaconProductPage` — info, ACC/ADV/TH/alarm/hall/DFU, … |
| PIR / TOF | Sensor data streams, adv params (flat `tx_power` / `adv_interval`), DFU |

Beacon **DFU (batch 1205)** payload shape:

```json
{
  "beacon_type": 6,
  "firmware_url": "...",
  "init_data_url": "",
  "ble_dev": [{ "mac": "...", "passwd": "" }]
}
```

Disconnect listens for notify `1200` / `3210` and returns to gateway detail.

---

## Key Dependencies

| Package | Use |
|---------|-----|
| `flutter_blue_plus` | BLE scan / connect / GATT |
| `mqtt_client` | APP MQTT |
| `permission_handler` | Runtime permissions |
| `geolocator` | Location service checks (Android BLE scan) |
| `file_picker` | Local certificate / file selection |
| `shared_preferences` | APP MQTT + device list persistence |

---

