"""
A.R.C. Backend - FastAPI Main Application
Autonomous Resilient Circuit - Energy Operating System
"""

import asyncio
import os
from contextlib import asynccontextmanager
from typing import Optional

from fastapi import FastAPI, WebSocket, WebSocketDisconnect, HTTPException, Depends
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field
import uvicorn

from app.ml import LiquidInferenceEngine, EnergyPredictor, AnomalyDetector
from app.services.device_manager import DeviceManager
from app.services.arbitrage_agent import ArbitrageAgent
from app.services.zk_service import ZKProofService
from app.services.v2g_controller import V2GController

# ═══════════════════════════════════════════════════════════════════════════════
# APPLICATION SETUP
# ═══════════════════════════════════════════════════════════════════════════════

# Global service instances
inference_engine: Optional[LiquidInferenceEngine] = None
device_manager: Optional[DeviceManager] = None
arbitrage_agent: Optional[ArbitrageAgent] = None
zk_service: Optional[ZKProofService] = None
v2g_controller: Optional[V2GController] = None


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Initialize and cleanup services."""
    global inference_engine, device_manager, arbitrage_agent, zk_service, v2g_controller
    
    print("═" * 60)
    print("  A.R.C. - Autonomous Resilient Circuit")
    print("  Energy Operating System v1.0.0")
    print("═" * 60)
    
    # Initialize services
    print("[INIT] Loading Liquid Neural Network...")
    inference_engine = LiquidInferenceEngine(
        input_dim=16,
        hidden_dim=64,
        output_dim=4
    )
    
    print("[INIT] Starting Device Manager...")
    device_manager = DeviceManager()
    await device_manager.start()
    
    print("[INIT] Initializing Arbitrage Agent...")
    arbitrage_agent = ArbitrageAgent(inference_engine)
    
    print("[INIT] Connecting ZK Service...")
    zk_service = ZKProofService()
    await zk_service.connect()
    
    print("[INIT] Starting V2G Controller...")
    v2g_controller = V2GController()
    
    print("[READY] All systems operational")
    print("═" * 60)
    
    yield
    
    # Cleanup
    print("[SHUTDOWN] Stopping services...")
    if device_manager:
        await device_manager.stop()
    if zk_service:
        await zk_service.disconnect()


app = FastAPI(
    title="A.R.C. API",
    description="Autonomous Resilient Circuit - Energy Operating System",
    version="1.0.0",
    lifespan=lifespan
)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ═══════════════════════════════════════════════════════════════════════════════
# REQUEST/RESPONSE MODELS
# ═══════════════════════════════════════════════════════════════════════════════

class PredictionRequest(BaseModel):
    features: list[float] = Field(..., min_length=1)
    include_uncertainty: bool = False


class PredictionResponse(BaseModel):
    predictions: list[float]
    latency_ms: float
    uncertainty: Optional[list[float]] = None


class ArbitrageRequest(BaseModel):
    grid_frequency: float = Field(..., ge=59.0, le=61.0)
    current_soc: float = Field(..., ge=0, le=100)
    price_per_kwh: float = Field(..., ge=0)


class ArbitrageResponse(BaseModel):
    action: str
    power_kw: float
    expected_profit: float
    confidence: float


class V2GSessionRequest(BaseModel):
    vehicle_id: str
    mode: str = Field(..., pattern="^(charge|discharge|bidirectional)$")
    target_soc: Optional[float] = 80.0
    max_power_kw: Optional[float] = 7.2


class V2GSessionResponse(BaseModel):
    session_id: str
    status: str
    current_power_kw: float
    estimated_completion: str


class ZKAttestationRequest(BaseModel):
    energy_kwh: float
    timestamp: int
    anonymity_level: str = "maximum"


class ZKAttestationResponse(BaseModel):
    commitment: str
    proof: list[str]
    energy_bucket: int


# ═══════════════════════════════════════════════════════════════════════════════
# HEALTH & STATUS ENDPOINTS
# ═══════════════════════════════════════════════════════════════════════════════

@app.get("/")
async def root():
    """Root endpoint with system info."""
    return {
        "name": "A.R.C.",
        "version": "1.0.0",
        "status": "operational",
        "components": {
            "liquid_nn": "active",
            "v2g_protocol": "ISO 15118-20",
            "zk_layer": "StarkNet",
            "arbitrage_agent": "active"
        }
    }


@app.get("/health")
async def health_check():
    """Health check endpoint."""
    return {
        "status": "healthy",
        "inference_engine": inference_engine is not None,
        "device_manager": device_manager is not None,
        "arbitrage_agent": arbitrage_agent is not None,
        "zk_service": zk_service is not None and zk_service.is_connected
    }


@app.get("/status")
async def system_status():
    """Detailed system status."""
    devices = await device_manager.get_all_devices() if device_manager else []
    
    return {
        "system": {
            "uptime_seconds": 0,  # TODO: Track actual uptime
            "memory_usage_mb": 0,
            "cpu_usage_percent": 0
        },
        "neural_network": {
            "model": "Liquid-CfC-64",
            "latency_ms": inference_engine.last_latency_ms if inference_engine else 0,
            "predictions_total": 0
        },
        "devices": {
            "total": len(devices),
            "online": sum(1 for d in devices if d.get("online", False)),
            "types": {}
        },
        "arbitrage": {
            "active": arbitrage_agent.is_active if arbitrage_agent else False,
            "daily_profit": arbitrage_agent.daily_profit if arbitrage_agent else 0
        }
    }


# ═══════════════════════════════════════════════════════════════════════════════
# ML INFERENCE ENDPOINTS
# ═══════════════════════════════════════════════════════════════════════════════

@app.post("/ml/predict", response_model=PredictionResponse)
async def predict(request: PredictionRequest):
    """Run inference through Liquid Neural Network."""
    if not inference_engine:
        raise HTTPException(status_code=503, detail="Inference engine not initialized")
    
    try:
        import torch
        import time
        
        start = time.perf_counter()
        
        # Convert to tensor
        x = torch.tensor([request.features], dtype=torch.float32)
        
        # Run inference
        predictions = inference_engine.infer(x)
        
        latency = (time.perf_counter() - start) * 1000
        
        response = {
            "predictions": predictions[0].tolist(),
            "latency_ms": latency
        }
        
        if request.include_uncertainty:
            # Run multiple forward passes for uncertainty estimation
            samples = [inference_engine.infer(x)[0].tolist() for _ in range(10)]
            import numpy as np
            response["uncertainty"] = np.std(samples, axis=0).tolist()
        
        return response
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/ml/predict/stream")
async def predict_stream(websocket: WebSocket):
    """Streaming inference for real-time predictions."""
    await websocket.accept()
    
    try:
        while True:
            data = await websocket.receive_json()
            features = data.get("features", [])
            
            if features and inference_engine:
                import torch
                x = torch.tensor([features], dtype=torch.float32)
                predictions = inference_engine.infer(x)
                
                await websocket.send_json({
                    "predictions": predictions[0].tolist(),
                    "timestamp": data.get("timestamp", 0)
                })
                
    except WebSocketDisconnect:
        pass


@app.post("/ml/adapt")
async def online_adapt(request: PredictionRequest):
    """Trigger online adaptation with new data."""
    if not inference_engine:
        raise HTTPException(status_code=503, detail="Inference engine not initialized")
    
    # In production, this would update the model weights
    return {"status": "adaptation_queued", "samples": 1}


# ═══════════════════════════════════════════════════════════════════════════════
# ARBITRAGE ENDPOINTS
# ═══════════════════════════════════════════════════════════════════════════════

@app.post("/arbitrage/evaluate", response_model=ArbitrageResponse)
async def evaluate_arbitrage(request: ArbitrageRequest):
    """Evaluate arbitrage opportunity."""
    if not arbitrage_agent:
        raise HTTPException(status_code=503, detail="Arbitrage agent not initialized")
    
    try:
        result = await arbitrage_agent.evaluate(
            grid_frequency=request.grid_frequency,
            current_soc=request.current_soc,
            price_per_kwh=request.price_per_kwh
        )
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/arbitrage/start")
async def start_arbitrage():
    """Start arbitrage agent."""
    if not arbitrage_agent:
        raise HTTPException(status_code=503, detail="Arbitrage agent not initialized")
    
    await arbitrage_agent.start()
    return {"status": "started"}


@app.post("/arbitrage/stop")
async def stop_arbitrage():
    """Stop arbitrage agent."""
    if arbitrage_agent:
        await arbitrage_agent.stop()
    return {"status": "stopped"}


@app.get("/arbitrage/stats")
async def arbitrage_stats():
    """Get arbitrage statistics."""
    if not arbitrage_agent:
        raise HTTPException(status_code=503, detail="Arbitrage agent not initialized")
    
    return await arbitrage_agent.get_stats()


# ═══════════════════════════════════════════════════════════════════════════════
# V2G ENDPOINTS
# ═══════════════════════════════════════════════════════════════════════════════

@app.post("/v2g/session/start", response_model=V2GSessionResponse)
async def start_v2g_session(request: V2GSessionRequest):
    """Start a V2G charging session."""
    if not v2g_controller:
        raise HTTPException(status_code=503, detail="V2G controller not initialized")
    
    try:
        session = await v2g_controller.start_session(
            vehicle_id=request.vehicle_id,
            mode=request.mode,
            target_soc=request.target_soc,
            max_power_kw=request.max_power_kw
        )
        return session
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/v2g/session/{session_id}/stop")
async def stop_v2g_session(session_id: str):
    """Stop a V2G session."""
    if not v2g_controller:
        raise HTTPException(status_code=503, detail="V2G controller not initialized")
    
    await v2g_controller.stop_session(session_id)
    return {"status": "stopped", "session_id": session_id}


@app.get("/v2g/session/{session_id}")
async def get_v2g_session(session_id: str):
    """Get V2G session status."""
    if not v2g_controller:
        raise HTTPException(status_code=503, detail="V2G controller not initialized")
    
    session = await v2g_controller.get_session(session_id)
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    
    return session


@app.get("/v2g/sessions")
async def list_v2g_sessions():
    """List all active V2G sessions."""
    if not v2g_controller:
        raise HTTPException(status_code=503, detail="V2G controller not initialized")
    
    return await v2g_controller.list_sessions()


# ═══════════════════════════════════════════════════════════════════════════════
# ZK PRIVACY ENDPOINTS
# ═══════════════════════════════════════════════════════════════════════════════

@app.post("/zk/attest", response_model=ZKAttestationResponse)
async def create_attestation(request: ZKAttestationRequest):
    """Create a zero-knowledge energy attestation."""
    if not zk_service:
        raise HTTPException(status_code=503, detail="ZK service not initialized")
    
    try:
        attestation = await zk_service.create_attestation(
            energy_kwh=request.energy_kwh,
            timestamp=request.timestamp,
            anonymity_level=request.anonymity_level
        )
        return attestation
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.post("/zk/verify")
async def verify_attestation(commitment: str, proof: list[str]):
    """Verify a zero-knowledge attestation."""
    if not zk_service:
        raise HTTPException(status_code=503, detail="ZK service not initialized")
    
    try:
        valid = await zk_service.verify_attestation(commitment, proof)
        return {"valid": valid}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@app.get("/zk/stats")
async def zk_stats():
    """Get ZK service statistics."""
    if not zk_service:
        raise HTTPException(status_code=503, detail="ZK service not initialized")
    
    return await zk_service.get_stats()


# ═══════════════════════════════════════════════════════════════════════════════
# DEVICE ENDPOINTS
# ═══════════════════════════════════════════════════════════════════════════════

@app.get("/devices")
async def list_devices():
    """List all discovered devices."""
    if not device_manager:
        raise HTTPException(status_code=503, detail="Device manager not initialized")
    
    return await device_manager.get_all_devices()


@app.post("/devices/scan")
async def scan_devices():
    """Trigger device discovery scan."""
    if not device_manager:
        raise HTTPException(status_code=503, detail="Device manager not initialized")
    
    await device_manager.scan()
    return {"status": "scanning"}


@app.get("/devices/{device_id}")
async def get_device(device_id: str):
    """Get device details."""
    if not device_manager:
        raise HTTPException(status_code=503, detail="Device manager not initialized")
    
    device = await device_manager.get_device(device_id)
    if not device:
        raise HTTPException(status_code=404, detail="Device not found")
    
    return device


@app.post("/devices/{device_id}/command")
async def send_device_command(device_id: str, command: dict):
    """Send command to device."""
    if not device_manager:
        raise HTTPException(status_code=503, detail="Device manager not initialized")
    
    result = await device_manager.send_command(device_id, command)
    return result


# ═══════════════════════════════════════════════════════════════════════════════
# WEBSOCKET ENDPOINTS
# ═══════════════════════════════════════════════════════════════════════════════

@app.websocket("/ws/telemetry")
async def telemetry_websocket(websocket: WebSocket):
    """Real-time telemetry stream."""
    await websocket.accept()
    
    try:
        while True:
            # Send telemetry data every second
            telemetry = {
                "timestamp": 0,
                "grid_frequency": 60.0,
                "grid_voltage": 240.0,
                "solar_power_kw": 0,
                "battery_power_kw": 0,
                "battery_soc": 50,
                "grid_power_kw": 0
            }
            
            await websocket.send_json(telemetry)
            await asyncio.sleep(1)
            
    except WebSocketDisconnect:
        pass


@app.websocket("/ws/events")
async def events_websocket(websocket: WebSocket):
    """Real-time event stream."""
    await websocket.accept()
    
    try:
        while True:
            # Wait for events
            await asyncio.sleep(10)
            
    except WebSocketDisconnect:
        pass


# ═══════════════════════════════════════════════════════════════════════════════
# MAIN
# ═══════════════════════════════════════════════════════════════════════════════

if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        ssl_keyfile=os.getenv("SSL_KEY_PATH"),
        ssl_certfile=os.getenv("SSL_CERT_PATH")
    )
