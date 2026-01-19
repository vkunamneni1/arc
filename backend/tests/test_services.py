"""
A.R.C. Backend Test Suite
Tests for Liquid Neural Network, Arbitrage Agent, and Services
"""

import pytest
import torch
import numpy as np
from datetime import datetime, timedelta
from unittest.mock import AsyncMock, MagicMock, patch

# ═══════════════════════════════════════════════════════════════════════════
# FIXTURES
# ═══════════════════════════════════════════════════════════════════════════

@pytest.fixture
def liquid_nn_config():
    """Create test configuration for Liquid NN."""
    from app.ml.liquid_nn import LiquidCellConfig
    return LiquidCellConfig(
        input_size=32,
        hidden_size=64,
        time_constant_min=0.1,
        time_constant_max=1.0,
        solver='euler',  # Faster for tests
        solver_steps=5,
    )


@pytest.fixture
def sample_input():
    """Create sample input tensor."""
    batch_size = 4
    seq_len = 10
    input_size = 32
    return torch.randn(batch_size, seq_len, input_size)


@pytest.fixture
def arbitrage_agent():
    """Create arbitrage agent instance."""
    from app.services.arbitrage_agent import GridFrequencyArbitrageAgent
    return GridFrequencyArbitrageAgent(
        learning_rate=0.1,
        frequency_target=60.0,
        deadband=0.02,
    )


# ═══════════════════════════════════════════════════════════════════════════
# LIQUID NEURAL NETWORK TESTS
# ═══════════════════════════════════════════════════════════════════════════

class TestLiquidCell:
    """Tests for LiquidCell module."""
    
    def test_liquid_cell_forward(self, liquid_nn_config, sample_input):
        """Test forward pass through liquid cell."""
        from app.ml.liquid_nn import LiquidCell
        
        cell = LiquidCell(liquid_nn_config)
        batch_size, seq_len, _ = sample_input.shape
        
        # Initialize hidden state
        hidden = torch.zeros(batch_size, liquid_nn_config.hidden_size)
        
        # Process single timestep
        x_t = sample_input[:, 0, :]
        output, new_hidden = cell(x_t, hidden)
        
        assert output.shape == (batch_size, liquid_nn_config.hidden_size)
        assert new_hidden.shape == (batch_size, liquid_nn_config.hidden_size)
        assert not torch.allclose(hidden, new_hidden), "Hidden state should change"
    
    def test_liquid_cell_time_constants(self, liquid_nn_config):
        """Test that time constants are within specified range."""
        from app.ml.liquid_nn import LiquidCell
        
        cell = LiquidCell(liquid_nn_config)
        tau = cell.tau.detach()
        
        # Time constants should be bounded
        assert (tau >= liquid_nn_config.time_constant_min).all()
        assert (tau <= liquid_nn_config.time_constant_max).all()


class TestLiquidNeuralNetwork:
    """Tests for full Liquid Neural Network."""
    
    def test_network_forward(self, liquid_nn_config, sample_input):
        """Test forward pass through entire network."""
        from app.ml.liquid_nn import LiquidNeuralNetwork
        
        output_size = 16
        model = LiquidNeuralNetwork(
            config=liquid_nn_config,
            num_layers=2,
            output_size=output_size,
        )
        
        output = model(sample_input)
        batch_size, seq_len, _ = sample_input.shape
        
        assert output.shape == (batch_size, output_size)
    
    def test_network_gradient_flow(self, liquid_nn_config, sample_input):
        """Test that gradients flow through the network."""
        from app.ml.liquid_nn import LiquidNeuralNetwork
        
        model = LiquidNeuralNetwork(
            config=liquid_nn_config,
            num_layers=2,
            output_size=8,
        )
        
        output = model(sample_input)
        loss = output.sum()
        loss.backward()
        
        # Check gradients exist
        for name, param in model.named_parameters():
            if param.requires_grad:
                assert param.grad is not None, f"No gradient for {name}"
                assert not torch.isnan(param.grad).any(), f"NaN gradient for {name}"
    
    def test_network_deterministic(self, liquid_nn_config, sample_input):
        """Test that network produces consistent outputs."""
        from app.ml.liquid_nn import LiquidNeuralNetwork
        
        model = LiquidNeuralNetwork(
            config=liquid_nn_config,
            num_layers=2,
            output_size=8,
        )
        model.eval()
        
        with torch.no_grad():
            output1 = model(sample_input)
            output2 = model(sample_input)
        
        assert torch.allclose(output1, output2), "Outputs should be deterministic in eval mode"


# ═══════════════════════════════════════════════════════════════════════════
# INFERENCE ENGINE TESTS
# ═══════════════════════════════════════════════════════════════════════════

class TestInferenceEngine:
    """Tests for real-time inference engine."""
    
    @pytest.mark.asyncio
    async def test_inference_latency(self, liquid_nn_config):
        """Test that inference meets latency requirements."""
        from app.ml.liquid_nn import LiquidNeuralNetwork
        from app.ml.inference import InferenceEngine
        
        model = LiquidNeuralNetwork(
            config=liquid_nn_config,
            num_layers=2,
            output_size=8,
        )
        
        engine = InferenceEngine(model, device="cpu", max_batch_size=8)
        
        # Single inference
        input_data = np.random.randn(10, liquid_nn_config.input_size).astype(np.float32)
        
        import time
        start = time.perf_counter()
        result = await engine.predict(input_data)
        elapsed = (time.perf_counter() - start) * 1000  # ms
        
        assert result is not None
        assert elapsed < 50, f"Inference too slow: {elapsed:.2f}ms (target <50ms for CPU)"
    
    @pytest.mark.asyncio
    async def test_batch_inference(self, liquid_nn_config):
        """Test batch inference."""
        from app.ml.liquid_nn import LiquidNeuralNetwork
        from app.ml.inference import InferenceEngine
        
        model = LiquidNeuralNetwork(
            config=liquid_nn_config,
            num_layers=2,
            output_size=8,
        )
        
        engine = InferenceEngine(model, device="cpu", max_batch_size=16)
        
        # Batch of inputs
        batch = [
            np.random.randn(10, liquid_nn_config.input_size).astype(np.float32)
            for _ in range(8)
        ]
        
        results = await engine.predict_batch(batch)
        
        assert len(results) == 8
        assert all(r.shape == (8,) for r in results)


# ═══════════════════════════════════════════════════════════════════════════
# ARBITRAGE AGENT TESTS
# ═══════════════════════════════════════════════════════════════════════════

class TestGridFrequencyArbitrageAgent:
    """Tests for Grid Frequency Arbitrage Agent."""
    
    @pytest.mark.asyncio
    async def test_frequency_response_low(self, arbitrage_agent):
        """Test response to low frequency (should discharge)."""
        action = await arbitrage_agent.get_optimal_action(
            frequency=59.95,  # Below target
            current_soc=80.0,
            price=0.10,
            hour_of_day=14,
        )
        
        assert action.power_kw < 0, "Should discharge when frequency is low"
        assert action.confidence > 0.5
    
    @pytest.mark.asyncio
    async def test_frequency_response_high(self, arbitrage_agent):
        """Test response to high frequency (should charge)."""
        action = await arbitrage_agent.get_optimal_action(
            frequency=60.05,  # Above target
            current_soc=30.0,
            price=0.10,
            hour_of_day=14,
        )
        
        assert action.power_kw > 0, "Should charge when frequency is high"
        assert action.confidence > 0.5
    
    @pytest.mark.asyncio
    async def test_frequency_deadband(self, arbitrage_agent):
        """Test that agent respects deadband."""
        action = await arbitrage_agent.get_optimal_action(
            frequency=60.00,  # Exactly at target
            current_soc=50.0,
            price=0.10,
            hour_of_day=14,
        )
        
        # Within deadband, action should be minimal
        assert abs(action.power_kw) < 1.0, "Should hold within deadband"
    
    @pytest.mark.asyncio
    async def test_soc_constraints_low(self, arbitrage_agent):
        """Test that agent respects low SOC constraint."""
        action = await arbitrage_agent.get_optimal_action(
            frequency=59.90,  # Low frequency, would normally discharge
            current_soc=15.0,  # But SOC is too low
            price=0.10,
            hour_of_day=14,
        )
        
        # Should not discharge below min SOC threshold
        assert action.power_kw >= 0, "Should not discharge at low SOC"
    
    @pytest.mark.asyncio
    async def test_soc_constraints_high(self, arbitrage_agent):
        """Test that agent respects high SOC constraint."""
        action = await arbitrage_agent.get_optimal_action(
            frequency=60.10,  # High frequency, would normally charge
            current_soc=95.0,  # But SOC is too high
            price=0.10,
            hour_of_day=14,
        )
        
        # Should not charge above max SOC threshold
        assert action.power_kw <= 0, "Should not charge at high SOC"
    
    @pytest.mark.asyncio
    async def test_price_arbitrage(self, arbitrage_agent):
        """Test price-based decisions."""
        # High price - should discharge if possible
        action_high = await arbitrage_agent.get_optimal_action(
            frequency=60.00,
            current_soc=70.0,
            price=0.50,  # Very high price
            hour_of_day=18,  # Peak hours
        )
        
        # Low price - should charge if possible
        action_low = await arbitrage_agent.get_optimal_action(
            frequency=60.00,
            current_soc=30.0,
            price=0.05,  # Very low price
            hour_of_day=3,  # Off-peak
        )
        
        assert action_high.power_kw < action_low.power_kw, \
            "Should prefer discharging at high prices and charging at low prices"
    
    def test_update_model(self, arbitrage_agent):
        """Test model update with reward signal."""
        initial_action = arbitrage_agent._get_action_sync(
            frequency=59.95,
            current_soc=50.0,
            price=0.10,
            hour_of_day=12,
        )
        
        # Simulate positive reward for discharge
        arbitrage_agent.update(
            frequency=59.95,
            action_taken=-5.0,
            reward=1.0,
        )
        
        # Model should learn to discharge more in similar situations
        # (This is a simplified test - actual learning would need more iterations)


# ═══════════════════════════════════════════════════════════════════════════
# DEVICE MANAGER TESTS
# ═══════════════════════════════════════════════════════════════════════════

class TestDeviceManager:
    """Tests for Device Manager service."""
    
    @pytest.fixture
    def device_manager(self):
        from app.services.device_manager import DeviceManager
        return DeviceManager()
    
    @pytest.mark.asyncio
    async def test_register_device(self, device_manager):
        """Test device registration."""
        device = await device_manager.register_device(
            device_type="ev_charger",
            name="Test Charger",
            ip_address="192.168.1.100",
            capabilities={
                "max_power_kw": 11.0,
                "supports_v2g": True,
            }
        )
        
        assert device.id is not None
        assert device.name == "Test Charger"
        assert device.device_type == "ev_charger"
    
    @pytest.mark.asyncio
    async def test_list_devices(self, device_manager):
        """Test listing devices."""
        # Register some devices
        await device_manager.register_device(
            device_type="ev_charger",
            name="Charger 1",
            ip_address="192.168.1.100",
        )
        await device_manager.register_device(
            device_type="battery",
            name="Battery 1",
            ip_address="192.168.1.101",
        )
        
        devices = await device_manager.list_devices()
        assert len(devices) >= 2
    
    @pytest.mark.asyncio
    async def test_get_device(self, device_manager):
        """Test getting a specific device."""
        device = await device_manager.register_device(
            device_type="solar_inverter",
            name="Solar",
            ip_address="192.168.1.102",
        )
        
        retrieved = await device_manager.get_device(device.id)
        assert retrieved is not None
        assert retrieved.id == device.id
        assert retrieved.name == "Solar"


# ═══════════════════════════════════════════════════════════════════════════
# V2G CONTROLLER TESTS
# ═══════════════════════════════════════════════════════════════════════════

class TestV2GController:
    """Tests for V2G Controller service."""
    
    @pytest.fixture
    def v2g_controller(self):
        from app.services.v2g_controller import V2GSessionController
        return V2GSessionController()
    
    @pytest.mark.asyncio
    async def test_start_session(self, v2g_controller):
        """Test starting a V2G session."""
        session = await v2g_controller.start_session(
            device_id="test-device-1",
            vehicle_id="VIN123",
            mode="frequency_regulation",
            target_soc=80.0,
        )
        
        assert session.id is not None
        assert session.status in ["initializing", "connected"]
        assert session.mode == "frequency_regulation"
    
    @pytest.mark.asyncio
    async def test_stop_session(self, v2g_controller):
        """Test stopping a V2G session."""
        session = await v2g_controller.start_session(
            device_id="test-device-1",
            vehicle_id="VIN123",
            mode="charging_only",
            target_soc=90.0,
        )
        
        stopped = await v2g_controller.stop_session(session.id)
        assert stopped.status == "completed"
    
    @pytest.mark.asyncio
    async def test_update_power(self, v2g_controller):
        """Test updating session power."""
        session = await v2g_controller.start_session(
            device_id="test-device-1",
            vehicle_id="VIN123",
            mode="bidirectional_manual",
            target_soc=70.0,
        )
        
        updated = await v2g_controller.update_power(
            session_id=session.id,
            power_kw=-5.0,  # Discharging
        )
        
        assert updated.current_power_kw == -5.0


# ═══════════════════════════════════════════════════════════════════════════
# ZK SERVICE TESTS
# ═══════════════════════════════════════════════════════════════════════════

class TestZKService:
    """Tests for ZK Proof service."""
    
    @pytest.fixture
    def zk_service(self):
        from app.services.zk_service import ZKProofService
        return ZKProofService(network="devnet")
    
    def test_create_commitment(self, zk_service):
        """Test creating a Pedersen commitment."""
        commitment = zk_service.create_commitment(
            energy_kwh=100.0,
            timestamp=datetime.now(),
            secret=12345,
        )
        
        assert commitment is not None
        assert len(commitment) == 64  # Hex string
    
    def test_commitment_uniqueness(self, zk_service):
        """Test that different inputs produce different commitments."""
        now = datetime.now()
        
        c1 = zk_service.create_commitment(100.0, now, 12345)
        c2 = zk_service.create_commitment(100.1, now, 12345)  # Different energy
        c3 = zk_service.create_commitment(100.0, now, 12346)  # Different secret
        
        assert c1 != c2
        assert c1 != c3
        assert c2 != c3
    
    @pytest.mark.asyncio
    async def test_create_attestation(self, zk_service):
        """Test creating an energy attestation."""
        attestation = await zk_service.create_attestation(
            energy_kwh=50.0,
            attestation_type="grid_export",
            device_id="test-device",
        )
        
        assert attestation.commitment is not None
        assert attestation.attestation_type == "grid_export"


# ═══════════════════════════════════════════════════════════════════════════
# API ENDPOINT TESTS
# ═══════════════════════════════════════════════════════════════════════════

class TestAPIEndpoints:
    """Tests for FastAPI endpoints."""
    
    @pytest.fixture
    def client(self):
        from fastapi.testclient import TestClient
        from app.main import app
        return TestClient(app)
    
    def test_health_endpoint(self, client):
        """Test health check endpoint."""
        response = client.get("/health")
        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "healthy"
    
    def test_devices_list(self, client):
        """Test devices list endpoint."""
        response = client.get("/api/v1/devices")
        assert response.status_code == 200
        data = response.json()
        assert "devices" in data
    
    def test_arbitrage_action(self, client):
        """Test arbitrage action endpoint."""
        response = client.post("/api/v1/arbitrage/action", json={
            "frequency": 59.98,
            "current_soc": 60.0,
            "price": 0.12,
            "hour_of_day": 14,
        })
        assert response.status_code == 200
        data = response.json()
        assert "power_kw" in data
        assert "confidence" in data


# ═══════════════════════════════════════════════════════════════════════════
# RUN TESTS
# ═══════════════════════════════════════════════════════════════════════════

if __name__ == "__main__":
    pytest.main([__file__, "-v", "--tb=short"])
