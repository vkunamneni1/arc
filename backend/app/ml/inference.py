"""
A.R.C. ML Inference Service

Real-time inference using Liquid Neural Networks for:
- Grid load prediction
- Anomaly detection
- Price forecasting
- Frequency prediction
"""

import asyncio
import time
from typing import Dict, List, Optional, Tuple, Any
from dataclasses import dataclass, field
from collections import deque
import numpy as np
import torch
import torch.nn.functional as F
from datetime import datetime, timedelta

from .liquid_nn import (
    EnergyPredictor,
    AnomalyDetector,
    create_energy_predictor,
    create_anomaly_detector,
)


@dataclass
class TelemetryPoint:
    """Single telemetry measurement"""
    timestamp: float
    load_kw: float
    voltage_v: float
    frequency_hz: float
    temperature_c: float = 20.0
    solar_kw: float = 0.0
    price_per_kwh: float = 0.15


@dataclass
class PredictionResult:
    """Result of inference"""
    load_kw: float
    voltage_v: float
    frequency_hz: float
    price_per_kwh: float
    confidence: float
    timestamp: float
    inference_time_ms: float
    is_anomaly: bool = False
    anomaly_score: float = 0.0


@dataclass
class InferenceConfig:
    """Configuration for inference service"""
    sequence_length: int = 60  # 60 samples for context
    device: str = "cpu"
    batch_size: int = 1
    adaptation_enabled: bool = True
    adaptation_threshold: float = 0.1  # Adapt when error > 10%
    anomaly_threshold: float = 0.15


class LiquidInferenceEngine:
    """
    Real-time inference engine using Liquid Neural Networks.
    
    Features:
    - Streaming inference with sliding window
    - Online adaptation when predictions drift
    - Anomaly detection
    - Sub-5ms latency target
    """
    
    def __init__(self, config: InferenceConfig):
        self.config = config
        self.device = torch.device(config.device)
        
        # Initialize models
        self.predictor = create_energy_predictor(config.device)
        self.anomaly_detector = create_anomaly_detector(config.device)
        
        # Set to eval mode
        self.predictor.eval()
        self.anomaly_detector.eval()
        
        # Sliding window buffer
        self.buffer: deque = deque(maxlen=config.sequence_length)
        
        # Statistics tracking
        self.prediction_errors: deque = deque(maxlen=100)
        self.inference_times: deque = deque(maxlen=100)
        self.adaptation_count = 0
        
        # Normalization parameters (learned from data)
        self.input_mean = torch.zeros(8, device=self.device)
        self.input_std = torch.ones(8, device=self.device)
        
    def add_telemetry(self, point: TelemetryPoint) -> Optional[PredictionResult]:
        """
        Add telemetry point and optionally run inference.
        
        Returns prediction if buffer is full, None otherwise.
        """
        self.buffer.append(point)
        
        if len(self.buffer) >= self.config.sequence_length:
            return self.predict()
        return None
    
    @torch.no_grad()
    def predict(self) -> PredictionResult:
        """
        Run inference on current buffer.
        
        Returns:
            PredictionResult with predictions and metadata
        """
        start_time = time.perf_counter()
        
        # Convert buffer to tensor
        x = self._prepare_input()
        
        # Run prediction
        pred = self.predictor(x)
        
        # Run anomaly detection
        _, anomaly_score = self.anomaly_detector(x)
        
        # Extract results
        pred_np = pred[0].cpu().numpy()
        anomaly_np = anomaly_score[0].item()
        
        inference_time = (time.perf_counter() - start_time) * 1000  # ms
        self.inference_times.append(inference_time)
        
        # Calculate confidence (inverse of recent error)
        confidence = self._calculate_confidence()
        
        result = PredictionResult(
            load_kw=float(pred_np[0]),
            voltage_v=float(pred_np[1]),
            frequency_hz=float(pred_np[2]),
            price_per_kwh=float(pred_np[3]),
            confidence=confidence,
            timestamp=time.time(),
            inference_time_ms=inference_time,
            is_anomaly=anomaly_np > self.config.anomaly_threshold,
            anomaly_score=anomaly_np,
        )
        
        return result
    
    def _prepare_input(self) -> torch.Tensor:
        """Convert buffer to normalized tensor"""
        features = []
        
        for point in self.buffer:
            # Encode time
            time_sin, time_cos, day_sin, day_cos = EnergyPredictor.encode_time(point.timestamp)
            
            feature_vec = [
                point.load_kw,
                point.voltage_v,
                point.frequency_hz,
                time_sin,
                time_cos,
                day_sin,
                day_cos,
                point.temperature_c,
            ]
            features.append(feature_vec)
        
        x = torch.tensor(features, dtype=torch.float32, device=self.device)
        x = x.unsqueeze(0)  # Add batch dimension
        
        # Normalize
        x = (x - self.input_mean) / (self.input_std + 1e-6)
        
        return x
    
    def _calculate_confidence(self) -> float:
        """Calculate prediction confidence based on recent errors"""
        if len(self.prediction_errors) == 0:
            return 0.9  # Default high confidence
        
        mean_error = np.mean(list(self.prediction_errors))
        # Convert error to confidence (0-1 scale)
        confidence = max(0.0, 1.0 - mean_error)
        return float(confidence)
    
    def update_with_actual(self, actual: TelemetryPoint):
        """
        Update model with actual values for online learning.
        
        Called when we receive the actual value for a previous prediction.
        """
        if not self.config.adaptation_enabled:
            return
        
        if len(self.buffer) < self.config.sequence_length:
            return
        
        # Calculate prediction error
        x = self._prepare_input()
        pred = self.predictor(x)
        
        actual_tensor = torch.tensor([
            actual.load_kw,
            actual.voltage_v,
            actual.frequency_hz,
            actual.price_per_kwh,
        ], device=self.device)
        
        # Normalize actual
        pred_np = pred[0].cpu().numpy()
        actual_np = np.array([actual.load_kw, actual.voltage_v, 
                              actual.frequency_hz, actual.price_per_kwh])
        
        # Calculate relative error
        error = np.abs(pred_np - actual_np) / (np.abs(actual_np) + 1e-6)
        mean_error = error.mean()
        self.prediction_errors.append(mean_error)
        
        # Adapt if error exceeds threshold
        if mean_error > self.config.adaptation_threshold:
            self._adapt(x, actual_tensor.unsqueeze(0))
    
    def _adapt(self, x: torch.Tensor, y: torch.Tensor):
        """Perform online adaptation"""
        self.predictor.train()
        
        # Forward pass
        pred = self.predictor(x)
        loss = F.mse_loss(pred, y)
        
        # Backward pass
        loss.backward()
        
        # Update only fast-adaptation parameters
        with torch.no_grad():
            for name, param in self.predictor.named_parameters():
                if param.grad is not None and ('tau' in name or 'sigma' in name):
                    param -= 0.01 * param.grad
                    param.grad.zero_()
        
        self.predictor.eval()
        self.adaptation_count += 1
    
    def update_normalization(self, data: List[TelemetryPoint]):
        """Update input normalization statistics"""
        features = []
        for point in data:
            time_sin, time_cos, day_sin, day_cos = EnergyPredictor.encode_time(point.timestamp)
            features.append([
                point.load_kw, point.voltage_v, point.frequency_hz,
                time_sin, time_cos, day_sin, day_cos, point.temperature_c
            ])
        
        arr = np.array(features)
        self.input_mean = torch.tensor(arr.mean(axis=0), dtype=torch.float32, device=self.device)
        self.input_std = torch.tensor(arr.std(axis=0), dtype=torch.float32, device=self.device)
    
    def get_statistics(self) -> Dict[str, Any]:
        """Get inference statistics"""
        return {
            "buffer_size": len(self.buffer),
            "mean_inference_time_ms": np.mean(list(self.inference_times)) if self.inference_times else 0,
            "mean_prediction_error": np.mean(list(self.prediction_errors)) if self.prediction_errors else 0,
            "adaptation_count": self.adaptation_count,
            "device": str(self.device),
        }
    
    def save_model(self, path: str):
        """Save model state"""
        torch.save({
            "predictor": self.predictor.state_dict(),
            "anomaly_detector": self.anomaly_detector.state_dict(),
            "input_mean": self.input_mean,
            "input_std": self.input_std,
        }, path)
    
    def load_model(self, path: str):
        """Load model state"""
        checkpoint = torch.load(path, map_location=self.device)
        self.predictor.load_state_dict(checkpoint["predictor"])
        self.anomaly_detector.load_state_dict(checkpoint["anomaly_detector"])
        self.input_mean = checkpoint["input_mean"]
        self.input_std = checkpoint["input_std"]


class BatchInferenceEngine:
    """
    Batch inference for historical analysis and training.
    """
    
    def __init__(self, device: str = "cpu"):
        self.device = torch.device(device)
        self.predictor = create_energy_predictor(device)
        self.predictor.eval()
    
    @torch.no_grad()
    def predict_batch(self, sequences: np.ndarray) -> np.ndarray:
        """
        Run inference on a batch of sequences.
        
        Args:
            sequences: Array of shape (batch, seq_len, features)
            
        Returns:
            Predictions of shape (batch, output_features)
        """
        x = torch.tensor(sequences, dtype=torch.float32, device=self.device)
        pred = self.predictor(x)
        return pred.cpu().numpy()
    
    @torch.no_grad()
    def predict_with_uncertainty(self, sequences: np.ndarray, 
                                  n_samples: int = 10) -> Tuple[np.ndarray, np.ndarray]:
        """
        Predict with uncertainty estimation.
        
        Returns:
            mean: Mean predictions
            std: Uncertainty estimates
        """
        x = torch.tensor(sequences, dtype=torch.float32, device=self.device)
        mean, std = self.predictor.predict_with_uncertainty(x, n_samples)
        return mean.cpu().numpy(), std.cpu().numpy()


# Global inference engine (singleton pattern)
_inference_engine: Optional[LiquidInferenceEngine] = None


def get_inference_engine(config: Optional[InferenceConfig] = None) -> LiquidInferenceEngine:
    """Get or create global inference engine"""
    global _inference_engine
    
    if _inference_engine is None:
        if config is None:
            config = InferenceConfig()
        _inference_engine = LiquidInferenceEngine(config)
    
    return _inference_engine


async def run_inference_loop(
    telemetry_queue: asyncio.Queue,
    result_callback,
    stop_event: asyncio.Event,
):
    """
    Async inference loop for streaming data.
    
    Args:
        telemetry_queue: Queue of TelemetryPoint objects
        result_callback: Async function to call with results
        stop_event: Event to signal stop
    """
    engine = get_inference_engine()
    
    while not stop_event.is_set():
        try:
            point = await asyncio.wait_for(telemetry_queue.get(), timeout=1.0)
            result = engine.add_telemetry(point)
            
            if result is not None:
                await result_callback(result)
                
        except asyncio.TimeoutError:
            continue
        except Exception as e:
            print(f"Inference error: {e}")
            continue


__all__ = [
    'TelemetryPoint',
    'PredictionResult',
    'InferenceConfig',
    'LiquidInferenceEngine',
    'BatchInferenceEngine',
    'get_inference_engine',
    'run_inference_loop',
]
