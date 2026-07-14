import 'package:flutter/material.dart';

import '../../models/gateway_device.dart';
import '../theme/app_theme.dart';
import '../theme/device_detail_theme.dart';

class GatewayDeviceListTile extends StatelessWidget {
  const GatewayDeviceListTile({
    super.key,
    required this.device,
    this.onTap,
    this.onLongPress,
  });

  final GatewayDevice device;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final displayName = device.name.isNotEmpty ? device.name : device.mac;
    final online = device.isOnline;
    final statusColor = online ? AppTheme.titleBarColor : const Color(0xFFB3B3B3);

    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _OnlineIndicator(isOnline: online),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: DeviceDetailTheme.textPrimary,
                                ),
                              ),
                            ),
                            _DeviceTypeChip(isV2: device.isV2),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          device.mac.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFFB3B3B3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            online ? 'Online' : 'Offline',
                            style: TextStyle(
                              fontSize: 15,
                              color: statusColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.chevron_right,
                            color: statusColor,
                          ),
                        ],
                      ),
                      if (online && device.networkType == 1) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${device.wifiRssi}dBm',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF808080),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1, color: DeviceDetailTheme.divider),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnlineIndicator extends StatelessWidget {
  const _OnlineIndicator({required this.isOnline});

  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        color: isOnline ? const Color(0xFF4CAF50) : const Color(0xFFB3B3B3),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _DeviceTypeChip extends StatelessWidget {
  const _DeviceTypeChip({required this.isV2});

  final bool isV2;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.titleBarColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        isV2 ? 'V2' : 'V1',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppTheme.titleBarColor,
        ),
      ),
    );
  }
}
