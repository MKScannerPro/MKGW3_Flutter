# MKGW3 Flutter

Flutter configuration and management app for the MKGW3 Bluetooth gateway. Provision the gateway over BLE, then manage it remotely via MQTT. After the gateway is online, connect to scanned Beacons through the gateway and configure them downlink.

Native Android reference: `MKGW3_Android`.

---

## 1. Overview

```
┌────────────┐  MQTT (APP)    ┌──────────────┐  MQTT (device) ┌────────────┐
│  MKGW3 APP │◄──────────────►│  MQTT Broker │◄──────────────►│   MKGW3    │
└─────┬──────┘                └──────────────┘                └─────┬──────┘
      │ BLE provisioning                                              │ BLE scan
      └──────────────────────► MKGW3 gateway ◄───────────────────────┘
                                                                      │
                                                               Nearby Beacons
                                                               (downlink config
                                                                after connect)
```

Main flow:

1. **Connect APP MQTT** — Configure and connect to the broker from APP MQTT settings.
2. **Scan and add a gateway** — Long-press the device button, scan for `MKGW3-XXXX`, provision over BLE.
3. **Subscribe to device topics** — Gateway uplink on Publish / LWT topics indicates online status.
4. **Device detail (remote)** — Scan enable, live beacon list (3070), filters, upload options, system settings, OTA.
5. **Beacon downlink** — BLE-connect through the gateway; configure by product type (Other GATT, BXP-B-D, placeholders for other types).

---

## 2. Project Structure

| Path | Description |
|------|-------------|
| `lib/ble/` | BLE provisioning protocol (scan, connect, param read/write) |
| `lib/mqtt/` | MQTT client, message envelope, `msg_id` constants, `MqttDeviceApi` |
| `lib/services/app_controller.dart` | Device store, MQTT coordinator, scan result stream |
| `lib/ui/pages/add/` | BLE provisioning wizard |
| `lib/ui/pages/detail/` | Remote MQTT device detail, filters, settings, beacon downlink |
| `lib/models/` | `GatewayDevice`, `BeaconScanItem` |

---

## 3. Business Flow

### 3.1 APP MQTT Settings

Entry: home screen → settings icon → `AppMqttSettingsPage`.

Configure host, port, client ID, credentials, QoS, clean session, keepalive, subscribe/publish topics, LWT, and TLS mode. On connect, the app subscribes to the APP subscribe topic (if set) or each stored device Publish / LWT topic.

### 3.2 BLE Scan & Provisioning

Entry: `DeviceScannerPage` → `DeviceConfigPage` and sub-pages.

Long-press the gateway button for config-mode advertising. Provision MQTT, network (V1/V2), NTP, scanner filters, and related params over BLE. After reboot the gateway joins the network and appears online via MQTT.

### 3.3 Remote Device Detail

Entry: tap an online device on `HomePage` → `DeviceDetailPage`.

- **Scan config** — Enable/disable scan (1040/2040) and optional interval.
- **Live beacon list** — MQTT notify 3070, filtered by gateway MAC.
- **Scanner & Upload Option** — RSSI, MAC, ADV name, relationship, PHY, upload options, duplicate filter, type-specific filters; V2 adds scan mode, data parsing, upload interval.
- **Device Setting** — LED, time/NTP, OTA, device info, network report interval, communicate timeout, modify MQTT/network, reboot, factory reset, local rename.
- **Manage BLE devices** — Scanned list or manual MAC; connect by beacon type.

### 3.4 Beacon Downlink

`BleManagerPage` publishes connect commands (1100, 1150, 1350, …, 1300 Other). On success:

| Type | Page |
|------|------|
| Other | `OtherInfoPage` — full GATT read/write/notify |
| BXP-B-D | `BxpBdPage` — device info, LED, disconnect, power off, DFU |
| Other types | `BeaconPlaceholderPage` — MAC, disconnect, power off, DFU |

`BeaconDfuPage` — firmware URL; progress from 3203 (V1) or 3206 (V2 batch).

---

## Requirements

- Flutter SDK `^3.12.0`
- Physical device (BLE + MQTT broker access)
- Android/iOS permissions for Bluetooth and location (scanning)

## Quick Start

```bash
flutter pub get
flutter run
```

The app opens on `SplashPage`, then `HomePage`. Configure APP MQTT, add a gateway, and open device detail when online.

---

## MQTT Request-Response

`MqttDeviceApi` publishes to the gateway downlink topic and waits for a matching response:

- **Read** `X000` → response with same `msg_id` and `data` payload
- **Config** `X000` → response with same `msg_id` and `result_code` in `data`

Default timeout: 30 seconds.

---

## Repository

Cross-platform reference: [MKGW3_Android](../MKGW3_Android)
