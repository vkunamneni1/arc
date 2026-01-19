"""
A.R.C. V2G Controller
ISO 15118-20 Vehicle-to-Grid Session Management
"""

import asyncio
import uuid
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from enum import Enum
from typing import Dict, List, Optional, Any


class V2GMode(Enum):
    CHARGE = "charge"
    DISCHARGE = "discharge"
    BIDIRECTIONAL = "bidirectional"


class SessionState(Enum):
    INITIALIZING = "initializing"
    AUTHENTICATING = "authenticating"
    AUTHORIZED = "authorized"
    CHARGING = "charging"
    DISCHARGING = "discharging"
    PAUSED = "paused"
    STOPPING = "stopping"
    COMPLETED = "completed"
    ERROR = "error"


class ControlMode(Enum):
    SCHEDULED = "scheduled"
    DYNAMIC = "dynamic"
    DIRECT = "direct"


@dataclass
class ChargingSchedule:
    """ISO 15118-20 Charging Schedule"""
    start_time: datetime
    duration_seconds: int
    power_profile: List[float]  # kW values
    price_schedule: Optional[List[float]] = None


@dataclass
class V2GSession:
    """V2G Charging/Discharging Session"""
    session_id: str
    vehicle_id: str
    mode: V2GMode
    state: SessionState
    
    # Power parameters
    current_power_kw: float = 0.0
    max_power_kw: float = 7.2
    min_power_kw: float = 0.0
    
    # SOC tracking
    initial_soc: float = 0.0
    current_soc: float = 0.0
    target_soc: float = 80.0
    
    # Timing
    start_time: datetime = field(default_factory=datetime.now)
    estimated_completion: Optional[datetime] = None
    
    # Energy tracking
    energy_delivered_kwh: float = 0.0
    energy_received_kwh: float = 0.0
    
    # Control
    control_mode: ControlMode = ControlMode.DYNAMIC
    schedule: Optional[ChargingSchedule] = None
    
    # Protocol details
    protocol_version: str = "ISO 15118-20"
    evse_id: str = ""
    
    # Error handling
    error_code: Optional[str] = None
    error_message: Optional[str] = None

    def to_dict(self) -> Dict:
        return {
            "session_id": self.session_id,
            "vehicle_id": self.vehicle_id,
            "mode": self.mode.value,
            "status": self.state.value,
            "current_power_kw": self.current_power_kw,
            "max_power_kw": self.max_power_kw,
            "current_soc": self.current_soc,
            "target_soc": self.target_soc,
            "energy_delivered_kwh": self.energy_delivered_kwh,
            "energy_received_kwh": self.energy_received_kwh,
            "estimated_completion": self.estimated_completion.isoformat() if self.estimated_completion else None,
            "protocol": self.protocol_version,
            "control_mode": self.control_mode.value
        }


class V2GController:
    """
    ISO 15118-20 V2G Controller
    
    Manages bidirectional charging sessions with:
    - Dynamic power control
    - Price-based scheduling
    - Grid service signals
    - ZK-privacy attestations
    """

    def __init__(self):
        self.sessions: Dict[str, V2GSession] = {}
        self._update_task: Optional[asyncio.Task] = None
        self._running = False

    async def start(self):
        """Start the V2G controller."""
        self._running = True
        self._update_task = asyncio.create_task(self._update_loop())
        print("[V2G] Controller started")

    async def stop(self):
        """Stop the V2G controller."""
        self._running = False
        if self._update_task:
            self._update_task.cancel()
        print("[V2G] Controller stopped")

    async def _update_loop(self):
        """Update all active sessions."""
        while self._running:
            try:
                for session in self.sessions.values():
                    if session.state in [SessionState.CHARGING, SessionState.DISCHARGING]:
                        await self._update_session(session)
                await asyncio.sleep(1)
            except asyncio.CancelledError:
                break
            except Exception as e:
                print(f"[V2G] Update error: {e}")
                await asyncio.sleep(5)

    async def _update_session(self, session: V2GSession):
        """Update a single session's state."""
        import random
        
        if session.state == SessionState.CHARGING:
            # Simulate charging
            energy_rate = session.current_power_kw / 3600  # kWh per second
            session.energy_delivered_kwh += energy_rate
            
            # Update SOC (assuming 60 kWh battery)
            battery_capacity = 60.0
            soc_increase = (energy_rate / battery_capacity) * 100
            session.current_soc = min(100, session.current_soc + soc_increase)
            
            # Apply slight power variation
            session.current_power_kw = session.max_power_kw * random.uniform(0.95, 1.0)
            
            # Check if target reached
            if session.current_soc >= session.target_soc:
                session.state = SessionState.COMPLETED
                session.current_power_kw = 0
                
        elif session.state == SessionState.DISCHARGING:
            # Simulate discharging (V2G)
            energy_rate = session.current_power_kw / 3600
            session.energy_received_kwh += energy_rate
            
            battery_capacity = 60.0
            soc_decrease = (energy_rate / battery_capacity) * 100
            session.current_soc = max(20, session.current_soc - soc_decrease)
            
            # Check minimum SOC
            if session.current_soc <= 20:
                # Switch back to charging or pause
                session.state = SessionState.PAUSED
                session.current_power_kw = 0

        # Update estimated completion
        session.estimated_completion = await self._estimate_completion(session)

    async def _estimate_completion(self, session: V2GSession) -> datetime:
        """Estimate session completion time."""
        if session.current_power_kw <= 0:
            return datetime.now() + timedelta(hours=24)
        
        if session.state == SessionState.CHARGING:
            remaining_soc = session.target_soc - session.current_soc
            battery_capacity = 60.0  # kWh
            remaining_energy = (remaining_soc / 100) * battery_capacity
            hours_remaining = remaining_energy / session.current_power_kw
        else:
            # For discharging, estimate based on minimum SOC
            remaining_soc = session.current_soc - 20  # Minimum 20%
            battery_capacity = 60.0
            remaining_energy = (remaining_soc / 100) * battery_capacity
            hours_remaining = remaining_energy / session.current_power_kw
        
        return datetime.now() + timedelta(hours=hours_remaining)

    async def start_session(
        self,
        vehicle_id: str,
        mode: str,
        target_soc: Optional[float] = 80.0,
        max_power_kw: Optional[float] = 7.2
    ) -> Dict:
        """
        Start a new V2G session.
        
        Implements ISO 15118-20 session establishment:
        1. Session Setup Request/Response
        2. Authorization (Plug & Charge or EIM)
        3. Service Discovery
        4. Charging/Discharging Loop
        """
        session_id = f"v2g-{uuid.uuid4().hex[:12]}"
        
        # Determine mode
        v2g_mode = V2GMode(mode)
        
        # Create session
        session = V2GSession(
            session_id=session_id,
            vehicle_id=vehicle_id,
            mode=v2g_mode,
            state=SessionState.INITIALIZING,
            target_soc=target_soc or 80.0,
            max_power_kw=max_power_kw or 7.2,
            initial_soc=45.0,  # Simulated initial SOC
            current_soc=45.0,
            evse_id=f"EVSE-{uuid.uuid4().hex[:8]}"
        )
        
        # Store session
        self.sessions[session_id] = session
        
        # Run session establishment
        await self._establish_session(session)
        
        return session.to_dict()

    async def _establish_session(self, session: V2GSession):
        """Establish session following ISO 15118-20 protocol."""
        try:
            # Step 1: Session Setup
            session.state = SessionState.INITIALIZING
            await asyncio.sleep(0.1)  # Simulate protocol exchange
            
            # Step 2: Authentication (Plug & Charge)
            session.state = SessionState.AUTHENTICATING
            await self._authenticate_vehicle(session)
            
            # Step 3: Authorization
            session.state = SessionState.AUTHORIZED
            await asyncio.sleep(0.1)
            
            # Step 4: Start power delivery
            if session.mode in [V2GMode.CHARGE, V2GMode.BIDIRECTIONAL]:
                session.state = SessionState.CHARGING
                session.current_power_kw = session.max_power_kw
            else:
                session.state = SessionState.DISCHARGING
                session.current_power_kw = session.max_power_kw
            
            print(f"[V2G] Session {session.session_id} established - {session.state.value}")
            
        except Exception as e:
            session.state = SessionState.ERROR
            session.error_message = str(e)
            print(f"[V2G] Session establishment failed: {e}")

    async def _authenticate_vehicle(self, session: V2GSession):
        """
        Authenticate vehicle using ISO 15118-20 Plug & Charge.
        
        In production, this would:
        1. Exchange certificates (TLS)
        2. Verify vehicle contract
        3. Validate charging authorization
        """
        # Simulate certificate exchange
        await asyncio.sleep(0.1)
        
        # In production: verify X.509 certificates
        print(f"[V2G] Vehicle {session.vehicle_id} authenticated via Plug & Charge")

    async def stop_session(self, session_id: str):
        """Stop a V2G session gracefully."""
        session = self.sessions.get(session_id)
        if not session:
            return
        
        session.state = SessionState.STOPPING
        session.current_power_kw = 0
        
        await asyncio.sleep(0.1)  # Simulate power ramp-down
        
        session.state = SessionState.COMPLETED
        print(f"[V2G] Session {session_id} stopped")

    async def get_session(self, session_id: str) -> Optional[Dict]:
        """Get session details."""
        session = self.sessions.get(session_id)
        return session.to_dict() if session else None

    async def list_sessions(self) -> List[Dict]:
        """List all sessions."""
        return [s.to_dict() for s in self.sessions.values()]

    async def set_power(self, session_id: str, power_kw: float) -> bool:
        """Dynamically set session power (ISO 15118-20 Dynamic Control)."""
        session = self.sessions.get(session_id)
        if not session:
            return False
        
        # Clamp to limits
        power_kw = max(session.min_power_kw, min(session.max_power_kw, power_kw))
        session.current_power_kw = power_kw
        
        return True

    async def switch_mode(self, session_id: str, mode: str) -> bool:
        """Switch between charge/discharge (bidirectional mode)."""
        session = self.sessions.get(session_id)
        if not session or session.mode != V2GMode.BIDIRECTIONAL:
            return False
        
        if mode == "charge":
            session.state = SessionState.CHARGING
        elif mode == "discharge":
            session.state = SessionState.DISCHARGING
        else:
            return False
        
        return True

    async def get_grid_service_capacity(self) -> Dict:
        """Get available capacity for grid services."""
        total_charge_capacity = 0.0
        total_discharge_capacity = 0.0
        
        for session in self.sessions.values():
            if session.state in [SessionState.CHARGING, SessionState.DISCHARGING]:
                if session.mode in [V2GMode.BIDIRECTIONAL, V2GMode.DISCHARGE]:
                    if session.current_soc > 25:
                        total_discharge_capacity += session.max_power_kw
                if session.mode in [V2GMode.BIDIRECTIONAL, V2GMode.CHARGE]:
                    if session.current_soc < 90:
                        total_charge_capacity += session.max_power_kw
        
        return {
            "charge_capacity_kw": total_charge_capacity,
            "discharge_capacity_kw": total_discharge_capacity,
            "active_sessions": len([s for s in self.sessions.values() 
                                   if s.state in [SessionState.CHARGING, SessionState.DISCHARGING]])
        }
