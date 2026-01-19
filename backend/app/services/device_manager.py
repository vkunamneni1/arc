"""
A.R.C. Device Manager
Handles discovery and management of energy devices
"""

import asyncio
import uuid
from dataclasses import dataclass, field
from enum import Enum
from typing import Dict, List, Optional, Any
from datetime import datetime


class DeviceType(Enum):
    EV_CHARGER = "ev_charger"
    BATTERY = "battery"
    SOLAR = "solar"
    METER = "meter"
    HVAC = "hvac"
    WATER_HEATER = "water_heater"
    VEHICLE = "vehicle"
    SMART_PLUG = "smart_plug"
    UNKNOWN = "unknown"


class Protocol(Enum):
    MODBUS = "modbus"
    SUNSPEC = "sunspec"
    OCPP = "ocpp"
    ISO15118 = "iso15118"
    MATTER = "matter"
    ZIGBEE = "zigbee"
    ZWAVE = "zwave"
    HTTP = "http"


@dataclass
class Device:
    id: str
    name: str
    type: DeviceType
    protocol: Protocol
    address: str
    online: bool = True
    last_seen: datetime = field(default_factory=datetime.now)
    capabilities: Dict[str, Any] = field(default_factory=dict)
    telemetry: Dict[str, Any] = field(default_factory=dict)
    metadata: Dict[str, Any] = field(default_factory=dict)

    def to_dict(self) -> Dict:
        return {
            "id": self.id,
            "name": self.name,
            "type": self.type.value,
            "protocol": self.protocol.value,
            "address": self.address,
            "online": self.online,
            "last_seen": self.last_seen.isoformat(),
            "capabilities": self.capabilities,
            "telemetry": self.telemetry,
            "metadata": self.metadata
        }


class DeviceManager:
    """Manages device discovery, registration, and communication."""

    def __init__(self):
        self.devices: Dict[str, Device] = {}
        self._scanning = False
        self._scan_task: Optional[asyncio.Task] = None
        self._telemetry_task: Optional[asyncio.Task] = None

    async def start(self):
        """Start device manager background tasks."""
        # Start telemetry polling
        self._telemetry_task = asyncio.create_task(self._poll_telemetry())
        
        # Initial scan
        asyncio.create_task(self.scan())

    async def stop(self):
        """Stop device manager."""
        if self._scan_task:
            self._scan_task.cancel()
        if self._telemetry_task:
            self._telemetry_task.cancel()

    async def scan(self):
        """Scan for devices on all protocols."""
        if self._scanning:
            return
        
        self._scanning = True
        
        try:
            # Scan each protocol
            await asyncio.gather(
                self._scan_modbus(),
                self._scan_sunspec(),
                self._scan_ocpp(),
                self._scan_matter(),
                self._scan_zigbee()
            )
        finally:
            self._scanning = False

    async def _scan_modbus(self):
        """Scan for Modbus devices."""
        # Simulate discovery
        await asyncio.sleep(0.5)
        
        # Add simulated device
        device = Device(
            id=f"modbus-{uuid.uuid4().hex[:8]}",
            name="SolarEdge Inverter",
            type=DeviceType.SOLAR,
            protocol=Protocol.MODBUS,
            address="192.168.1.100:502",
            capabilities={
                "max_power_kw": 10.0,
                "phases": 1,
                "has_battery": False
            },
            telemetry={
                "power_kw": 7.2,
                "energy_today_kwh": 32.5,
                "voltage": 240.1,
                "frequency": 60.02
            }
        )
        self.devices[device.id] = device

    async def _scan_sunspec(self):
        """Scan for SunSpec devices."""
        await asyncio.sleep(0.3)
        
        device = Device(
            id=f"sunspec-{uuid.uuid4().hex[:8]}",
            name="Tesla Powerwall 2",
            type=DeviceType.BATTERY,
            protocol=Protocol.SUNSPEC,
            address="192.168.1.101:502",
            capabilities={
                "capacity_kwh": 13.5,
                "max_charge_kw": 5.0,
                "max_discharge_kw": 5.0,
                "chemistry": "NMC"
            },
            telemetry={
                "soc": 72.5,
                "power_kw": -2.1,
                "voltage": 51.2,
                "temperature_c": 28.3
            }
        )
        self.devices[device.id] = device

    async def _scan_ocpp(self):
        """Scan for OCPP chargers."""
        await asyncio.sleep(0.4)
        
        device = Device(
            id=f"ocpp-{uuid.uuid4().hex[:8]}",
            name="Wallbox Pulsar Plus",
            type=DeviceType.EV_CHARGER,
            protocol=Protocol.OCPP,
            address="ws://192.168.1.102:9000",
            capabilities={
                "max_power_kw": 7.7,
                "connector_type": "Type2",
                "v2g_capable": False,
                "smart_charging": True
            },
            telemetry={
                "status": "Available",
                "power_kw": 0,
                "energy_session_kwh": 0
            }
        )
        self.devices[device.id] = device
        
        # ISO 15118 charger
        v2g_charger = Device(
            id=f"iso15118-{uuid.uuid4().hex[:8]}",
            name="Wallbox Quasar 2",
            type=DeviceType.EV_CHARGER,
            protocol=Protocol.ISO15118,
            address="tls://192.168.1.103:15118",
            capabilities={
                "max_power_kw": 11.5,
                "connector_type": "CCS2",
                "v2g_capable": True,
                "bidirectional": True,
                "iso_version": "15118-20"
            },
            telemetry={
                "status": "Charging",
                "power_kw": 7.2,
                "direction": "to_vehicle",
                "vehicle_soc": 45
            }
        )
        self.devices[v2g_charger.id] = v2g_charger

    async def _scan_matter(self):
        """Scan for Matter devices."""
        await asyncio.sleep(0.2)
        
        device = Device(
            id=f"matter-{uuid.uuid4().hex[:8]}",
            name="Nest Thermostat",
            type=DeviceType.HVAC,
            protocol=Protocol.MATTER,
            address="matter://192.168.1.104",
            capabilities={
                "heating": True,
                "cooling": True,
                "fan": True,
                "humidity": True
            },
            telemetry={
                "current_temp_c": 22.5,
                "target_temp_c": 21.0,
                "humidity": 45,
                "mode": "cooling",
                "power_kw": 2.8
            }
        )
        self.devices[device.id] = device

    async def _scan_zigbee(self):
        """Scan for Zigbee devices."""
        await asyncio.sleep(0.3)
        
        device = Device(
            id=f"zigbee-{uuid.uuid4().hex[:8]}",
            name="Emporia Smart Plug",
            type=DeviceType.SMART_PLUG,
            protocol=Protocol.ZIGBEE,
            address="zigbee://0x00158D00012345",
            capabilities={
                "metering": True,
                "max_power_w": 1800,
                "controllable": True
            },
            telemetry={
                "power_w": 150,
                "voltage": 120.5,
                "on": True
            }
        )
        self.devices[device.id] = device

    async def _poll_telemetry(self):
        """Poll device telemetry periodically."""
        while True:
            try:
                for device in self.devices.values():
                    if device.online:
                        # Update telemetry (simulated)
                        await self._update_device_telemetry(device)
                        device.last_seen = datetime.now()
                
                await asyncio.sleep(1)
            except asyncio.CancelledError:
                break
            except Exception as e:
                print(f"Telemetry polling error: {e}")
                await asyncio.sleep(5)

    async def _update_device_telemetry(self, device: Device):
        """Update telemetry for a specific device."""
        import random
        
        if device.type == DeviceType.SOLAR:
            device.telemetry["power_kw"] = max(0, device.telemetry.get("power_kw", 5) + random.uniform(-0.5, 0.5))
        
        elif device.type == DeviceType.BATTERY:
            power = device.telemetry.get("power_kw", 0)
            soc = device.telemetry.get("soc", 50)
            soc -= power * 0.1
            device.telemetry["soc"] = max(0, min(100, soc))
        
        elif device.type == DeviceType.EV_CHARGER:
            if device.telemetry.get("status") == "Charging":
                device.telemetry["power_kw"] = device.capabilities.get("max_power_kw", 7.2) * random.uniform(0.8, 1.0)

    async def get_all_devices(self) -> List[Dict]:
        """Get all devices as dictionaries."""
        return [device.to_dict() for device in self.devices.values()]

    async def get_device(self, device_id: str) -> Optional[Dict]:
        """Get a specific device."""
        device = self.devices.get(device_id)
        return device.to_dict() if device else None

    async def send_command(self, device_id: str, command: Dict) -> Dict:
        """Send command to a device."""
        device = self.devices.get(device_id)
        if not device:
            return {"error": "Device not found"}
        
        action = command.get("action")
        
        if action == "set_power":
            power = command.get("power_kw", 0)
            device.telemetry["power_kw"] = power
            return {"success": True, "power_kw": power}
        
        elif action == "set_soc_target":
            target = command.get("soc", 80)
            device.metadata["soc_target"] = target
            return {"success": True, "soc_target": target}
        
        elif action == "start_charge":
            device.telemetry["status"] = "Charging"
            return {"success": True, "status": "Charging"}
        
        elif action == "stop_charge":
            device.telemetry["status"] = "Available"
            device.telemetry["power_kw"] = 0
            return {"success": True, "status": "Available"}
        
        return {"error": f"Unknown action: {action}"}
