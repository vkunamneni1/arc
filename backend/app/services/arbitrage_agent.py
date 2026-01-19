"""
A.R.C. Grid Frequency Arbitrage Agent
AI-powered agent for grid services and frequency regulation
"""

import asyncio
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from enum import Enum
from typing import Dict, List, Optional, Any
import random


class ArbitrageMode(Enum):
    AUTOMATIC = "automatic"
    MANUAL = "manual"
    REGULATION_ONLY = "regulation_only"
    PRICE_ONLY = "price_only"
    DISABLED = "disabled"


class ArbitrageAction(Enum):
    STANDBY = "standby"
    REG_UP = "reg_up"        # Discharge to support under-frequency
    REG_DOWN = "reg_down"    # Charge to absorb over-frequency
    PEAK_SHAVE = "peak_shave"
    PRICE_BUY = "price_buy"
    PRICE_SELL = "price_sell"


@dataclass
class ArbitrageEvent:
    timestamp: datetime
    action: ArbitrageAction
    grid_frequency: float
    power_kw: float
    profit: float
    confidence: float
    reason: str


@dataclass
class ArbitrageStats:
    session_profit: float = 0.0
    daily_profit: float = 0.0
    monthly_profit: float = 0.0
    total_events: int = 0
    reg_up_events: int = 0
    reg_down_events: int = 0
    energy_traded_kwh: float = 0.0


class ArbitrageAgent:
    """
    Grid Frequency Arbitrage Agent
    
    Uses Liquid Neural Network for:
    - Grid frequency prediction
    - Price forecasting
    - Optimal dispatch timing
    - Risk assessment
    """

    # Frequency thresholds (Hz)
    FREQ_NOMINAL = 60.0
    FREQ_REG_UP_THRESHOLD = 59.95    # Start discharging below this
    FREQ_REG_DOWN_THRESHOLD = 60.05  # Start charging above this
    FREQ_CRITICAL_LOW = 59.90
    FREQ_CRITICAL_HIGH = 60.10
    
    # Power limits (kW)
    MAX_REG_POWER = 5.0
    
    # SOC limits (%)
    MIN_SOC = 20.0
    MAX_SOC = 85.0
    TARGET_SOC = 50.0
    
    # Pricing
    ANCILLARY_RATE = 0.05  # $/kW for frequency regulation

    def __init__(self, inference_engine=None):
        self.inference_engine = inference_engine
        self.mode = ArbitrageMode.AUTOMATIC
        self.is_active = False
        
        # State
        self.current_soc = 50.0
        self.current_frequency = 60.0
        self.current_price = 0.12
        
        # Stats
        self.stats = ArbitrageStats()
        self.events: List[ArbitrageEvent] = []
        
        # Task
        self._task: Optional[asyncio.Task] = None
        
        # Market data
        self.price_history: List[float] = []
        self.frequency_history: List[float] = []

    async def start(self):
        """Start arbitrage agent."""
        if self.is_active:
            return
        
        self.is_active = True
        self._task = asyncio.create_task(self._run_loop())
        print("[ARBITRAGE] Agent started")

    async def stop(self):
        """Stop arbitrage agent."""
        self.is_active = False
        if self._task:
            self._task.cancel()
            try:
                await self._task
            except asyncio.CancelledError:
                pass
        print("[ARBITRAGE] Agent stopped")

    async def _run_loop(self):
        """Main arbitrage loop."""
        while self.is_active:
            try:
                # Get current grid state (simulated)
                grid_state = await self._get_grid_state()
                
                # Evaluate arbitrage opportunity
                result = await self.evaluate(
                    grid_frequency=grid_state["frequency"],
                    current_soc=self.current_soc,
                    price_per_kwh=grid_state["price"]
                )
                
                # Execute if profitable
                if result["action"] != "standby" and result["confidence"] > 0.7:
                    await self._execute_action(result)
                
                await asyncio.sleep(1)
                
            except asyncio.CancelledError:
                break
            except Exception as e:
                print(f"[ARBITRAGE] Error: {e}")
                await asyncio.sleep(5)

    async def _get_grid_state(self) -> Dict:
        """Get current grid state (simulated)."""
        # Simulate grid frequency variation
        freq_drift = random.gauss(0, 0.03)
        self.current_frequency = 60.0 + freq_drift
        
        # Simulate price variation based on time
        hour = datetime.now().hour
        peak_factor = 1.0 + (0.5 if 16 <= hour <= 21 else 0)
        self.current_price = 0.12 * peak_factor + random.uniform(-0.01, 0.01)
        
        # Update histories
        self.frequency_history.append(self.current_frequency)
        if len(self.frequency_history) > 3600:
            self.frequency_history.pop(0)
        
        self.price_history.append(self.current_price)
        if len(self.price_history) > 3600:
            self.price_history.pop(0)
        
        return {
            "frequency": self.current_frequency,
            "price": self.current_price,
            "voltage": 240.0 + random.uniform(-2, 2)
        }

    async def evaluate(
        self,
        grid_frequency: float,
        current_soc: float,
        price_per_kwh: float
    ) -> Dict:
        """
        Evaluate arbitrage opportunity.
        
        Uses the Liquid Neural Network to:
        1. Predict near-term frequency trajectory
        2. Estimate optimal response power
        3. Calculate expected profit and confidence
        """
        self.current_soc = current_soc
        
        # Default response
        result = {
            "action": "standby",
            "power_kw": 0.0,
            "expected_profit": 0.0,
            "confidence": 0.0,
            "reason": "Frequency within nominal range"
        }
        
        if self.mode == ArbitrageMode.DISABLED:
            result["reason"] = "Arbitrage disabled"
            return result
        
        # Check frequency deviation
        freq_deviation = grid_frequency - self.FREQ_NOMINAL
        
        # Regulation Up (under-frequency - discharge battery to grid)
        if grid_frequency < self.FREQ_REG_UP_THRESHOLD:
            if current_soc > self.MIN_SOC:
                # Calculate power response proportional to deviation
                power_factor = min(1.0, abs(self.FREQ_REG_UP_THRESHOLD - grid_frequency) / 0.05)
                power_kw = self.MAX_REG_POWER * power_factor
                
                # Calculate expected profit
                duration_hours = 1 / 3600  # 1 second
                profit = power_kw * self.ANCILLARY_RATE * duration_hours
                
                # Use ML to estimate confidence
                confidence = await self._estimate_confidence(
                    action="reg_up",
                    frequency=grid_frequency,
                    power=power_kw
                )
                
                result = {
                    "action": "reg_up",
                    "power_kw": power_kw,
                    "expected_profit": profit,
                    "confidence": confidence,
                    "reason": f"Under-frequency ({grid_frequency:.3f} Hz) - discharging to support grid"
                }
        
        # Regulation Down (over-frequency - charge battery from grid)
        elif grid_frequency > self.FREQ_REG_DOWN_THRESHOLD:
            if current_soc < self.MAX_SOC:
                power_factor = min(1.0, abs(grid_frequency - self.FREQ_REG_DOWN_THRESHOLD) / 0.05)
                power_kw = self.MAX_REG_POWER * power_factor
                
                duration_hours = 1 / 3600
                profit = power_kw * self.ANCILLARY_RATE * duration_hours * 0.8  # Slightly lower for reg-down
                
                confidence = await self._estimate_confidence(
                    action="reg_down",
                    frequency=grid_frequency,
                    power=power_kw
                )
                
                result = {
                    "action": "reg_down",
                    "power_kw": power_kw,
                    "expected_profit": profit,
                    "confidence": confidence,
                    "reason": f"Over-frequency ({grid_frequency:.3f} Hz) - charging to absorb excess"
                }
        
        # Price arbitrage (if enabled)
        elif self.mode in [ArbitrageMode.AUTOMATIC, ArbitrageMode.PRICE_ONLY]:
            result = await self._evaluate_price_arbitrage(price_per_kwh, current_soc)
        
        return result

    async def _evaluate_price_arbitrage(
        self,
        price_per_kwh: float,
        current_soc: float
    ) -> Dict:
        """Evaluate price-based arbitrage opportunity."""
        if len(self.price_history) < 60:
            return {
                "action": "standby",
                "power_kw": 0.0,
                "expected_profit": 0.0,
                "confidence": 0.0,
                "reason": "Insufficient price history"
            }
        
        avg_price = sum(self.price_history[-60:]) / 60
        
        # Buy low
        if price_per_kwh < avg_price * 0.9 and current_soc < self.MAX_SOC:
            power_kw = 3.0  # Moderate charging
            profit = (avg_price - price_per_kwh) * power_kw / 3600
            
            return {
                "action": "price_buy",
                "power_kw": power_kw,
                "expected_profit": profit,
                "confidence": 0.6,
                "reason": f"Price ({price_per_kwh:.3f}) below average ({avg_price:.3f})"
            }
        
        # Sell high
        elif price_per_kwh > avg_price * 1.1 and current_soc > self.MIN_SOC + 10:
            power_kw = 3.0
            profit = (price_per_kwh - avg_price) * power_kw / 3600
            
            return {
                "action": "price_sell",
                "power_kw": power_kw,
                "expected_profit": profit,
                "confidence": 0.6,
                "reason": f"Price ({price_per_kwh:.3f}) above average ({avg_price:.3f})"
            }
        
        return {
            "action": "standby",
            "power_kw": 0.0,
            "expected_profit": 0.0,
            "confidence": 0.0,
            "reason": "No price arbitrage opportunity"
        }

    async def _estimate_confidence(
        self,
        action: str,
        frequency: float,
        power: float
    ) -> float:
        """Use ML to estimate action confidence."""
        if self.inference_engine is None:
            # Heuristic confidence
            freq_deviation = abs(frequency - self.FREQ_NOMINAL)
            return min(0.95, 0.5 + freq_deviation * 10)
        
        try:
            import torch
            
            # Prepare features
            features = [
                frequency,
                freq_deviation,
                power,
                self.current_soc / 100,
                self.current_price,
                len([e for e in self.events[-10:] if e.action.value == action]) / 10,  # Recent action frequency
                *self.frequency_history[-8:] if len(self.frequency_history) >= 8 else [60.0] * 8
            ]
            
            # Pad to expected input size
            while len(features) < 16:
                features.append(0.0)
            
            x = torch.tensor([features[:16]], dtype=torch.float32)
            output = self.inference_engine.infer(x)
            
            # Interpret output as confidence
            confidence = float(torch.sigmoid(output[0, 0]))
            return confidence
            
        except Exception as e:
            print(f"[ARBITRAGE] ML confidence estimation failed: {e}")
            return 0.7

    async def _execute_action(self, result: Dict):
        """Execute an arbitrage action."""
        action = ArbitrageAction(result["action"])
        power_kw = result["power_kw"]
        profit = result["expected_profit"]
        
        # Update SOC based on action
        if action in [ArbitrageAction.REG_UP, ArbitrageAction.PRICE_SELL]:
            # Discharging
            self.current_soc -= power_kw * 0.1  # Simplified SOC update
        else:
            # Charging
            self.current_soc += power_kw * 0.1
        
        self.current_soc = max(0, min(100, self.current_soc))
        
        # Record event
        event = ArbitrageEvent(
            timestamp=datetime.now(),
            action=action,
            grid_frequency=self.current_frequency,
            power_kw=power_kw,
            profit=profit,
            confidence=result["confidence"],
            reason=result["reason"]
        )
        self.events.append(event)
        
        # Keep only recent events
        if len(self.events) > 1000:
            self.events = self.events[-1000:]
        
        # Update stats
        self.stats.session_profit += profit
        self.stats.daily_profit += profit
        self.stats.monthly_profit += profit
        self.stats.total_events += 1
        self.stats.energy_traded_kwh += power_kw / 3600
        
        if action == ArbitrageAction.REG_UP:
            self.stats.reg_up_events += 1
        elif action == ArbitrageAction.REG_DOWN:
            self.stats.reg_down_events += 1

    async def get_stats(self) -> Dict:
        """Get arbitrage statistics."""
        recent_events = self.events[-20:] if self.events else []
        
        return {
            "is_active": self.is_active,
            "mode": self.mode.value,
            "current_frequency": self.current_frequency,
            "current_soc": self.current_soc,
            "current_price": self.current_price,
            "stats": {
                "session_profit": round(self.stats.session_profit, 4),
                "daily_profit": round(self.stats.daily_profit, 4),
                "monthly_profit": round(self.stats.monthly_profit, 4),
                "total_events": self.stats.total_events,
                "reg_up_events": self.stats.reg_up_events,
                "reg_down_events": self.stats.reg_down_events,
                "energy_traded_kwh": round(self.stats.energy_traded_kwh, 3)
            },
            "recent_events": [
                {
                    "timestamp": e.timestamp.isoformat(),
                    "action": e.action.value,
                    "frequency": round(e.grid_frequency, 3),
                    "power_kw": round(e.power_kw, 2),
                    "profit": round(e.profit, 4),
                    "confidence": round(e.confidence, 2)
                }
                for e in reversed(recent_events)
            ]
        }
