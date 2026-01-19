"""
A.R.C. Liquid Neural Network Implementation

Implements Continuous-time Neural Networks using Neural ODEs
for real-time grid prediction and adaptive learning on edge devices.

Based on:
- Neural Circuit Policies (ncps) from TU Wien
- Neural Ordinary Differential Equations (torchdiffeq)

The key innovation: The model continuously adapts its differential
equations to learn from streaming data without retraining.
"""

import torch
import torch.nn as nn
import numpy as np
from typing import Optional, Tuple, List, Dict, Any
from dataclasses import dataclass
from enum import Enum

# Try to import Neural ODE libraries
try:
    from torchdiffeq import odeint, odeint_adjoint
    HAS_TORCHDIFFEQ = True
except ImportError:
    HAS_TORCHDIFFEQ = False

try:
    from ncps.torch import CfC, LTC
    from ncps.wirings import AutoNCP, NCP
    HAS_NCPS = True
except ImportError:
    HAS_NCPS = False


class ODESolver(Enum):
    """Available ODE solvers for Neural ODEs"""
    EULER = "euler"
    MIDPOINT = "midpoint"
    RK4 = "rk4"
    DOPRI5 = "dopri5"  # Adaptive step size
    ADAPTIVE_HEUN = "adaptive_heun"


@dataclass
class LiquidNNConfig:
    """Configuration for Liquid Neural Network"""
    input_size: int = 8  # voltage, current, power, frequency, etc.
    hidden_size: int = 64
    output_size: int = 4  # predicted voltage, frequency, load, price
    num_layers: int = 2
    solver: ODESolver = ODESolver.DOPRI5
    rtol: float = 1e-3  # Relative tolerance for adaptive solver
    atol: float = 1e-4  # Absolute tolerance
    use_adjoint: bool = True  # Memory-efficient backprop
    adapt_rate: float = 0.01  # Online adaptation learning rate


class LiquidODEFunc(nn.Module):
    """
    Neural ODE function: dx/dt = f(x, I, t)
    
    This defines the continuous dynamics of the liquid neural network.
    The key is that the time constant allows adaptation to irregular
    sampling rates and out-of-distribution data.
    """
    
    def __init__(self, hidden_size: int, input_size: int):
        super().__init__()
        self.hidden_size = hidden_size
        self.input_size = input_size
        
        # Learnable time constants (tau) for each hidden unit
        self.tau = nn.Parameter(torch.ones(hidden_size) * 0.5)
        
        # Input-to-hidden mapping
        self.W_in = nn.Linear(input_size, hidden_size)
        
        # Hidden-to-hidden dynamics (recurrent)
        self.W_rec = nn.Linear(hidden_size, hidden_size, bias=False)
        
        # Nonlinearity modulation
        self.sigma = nn.Parameter(torch.ones(hidden_size))
        
        # Bias term
        self.bias = nn.Parameter(torch.zeros(hidden_size))
        
    def forward(self, t: torch.Tensor, state: torch.Tensor, 
                inputs: Optional[torch.Tensor] = None) -> torch.Tensor:
        """
        Compute dx/dt for the ODE solver.
        
        The dynamics follow: tau * dx/dt = -x + sigma * tanh(W_rec @ x + W_in @ I + b)
        
        This is a continuous-time RNN that can interpolate between samples.
        """
        # Ensure tau is positive
        tau = torch.abs(self.tau) + 1e-6
        
        # Compute activation
        h = self.W_rec(state)
        if inputs is not None:
            h = h + self.W_in(inputs)
        h = h + self.bias
        
        # Apply modulated nonlinearity
        activation = self.sigma * torch.tanh(h)
        
        # Compute derivative: dx/dt = (-x + activation) / tau
        dxdt = (-state + activation) / tau
        
        return dxdt


class LiquidNeuralNetwork(nn.Module):
    """
    Liquid Neural Network using Neural ODEs
    
    Key features:
    1. Continuous-time dynamics adapt to irregular sampling
    2. Time constants allow modeling of multiple timescales
    3. Online adaptation capability for streaming data
    4. Robust to out-of-distribution inputs
    """
    
    def __init__(self, config: LiquidNNConfig):
        super().__init__()
        self.config = config
        
        # Input encoder
        self.encoder = nn.Sequential(
            nn.Linear(config.input_size, config.hidden_size),
            nn.LayerNorm(config.hidden_size),
            nn.SiLU(),
        )
        
        # ODE function defining the dynamics
        self.ode_func = LiquidODEFunc(config.hidden_size, config.hidden_size)
        
        # Output decoder
        self.decoder = nn.Sequential(
            nn.Linear(config.hidden_size, config.hidden_size // 2),
            nn.SiLU(),
            nn.Linear(config.hidden_size // 2, config.output_size),
        )
        
        # Online adaptation parameters
        self.register_buffer('running_mean', torch.zeros(config.input_size))
        self.register_buffer('running_var', torch.ones(config.input_size))
        self.register_buffer('adaptation_step', torch.tensor(0))
        
        # Select ODE solver
        self.solver_method = config.solver.value
        self.use_adjoint = config.use_adjoint
        self.rtol = config.rtol
        self.atol = config.atol
        
    def forward(self, x: torch.Tensor, 
                timestamps: Optional[torch.Tensor] = None,
                return_trajectory: bool = False) -> torch.Tensor:
        """
        Forward pass through the Liquid Neural Network.
        
        Args:
            x: Input tensor of shape (batch, seq_len, input_size)
            timestamps: Optional time points for each sample
            return_trajectory: If True, return full ODE trajectory
            
        Returns:
            Predictions of shape (batch, output_size) or trajectory
        """
        batch_size, seq_len, _ = x.shape
        
        # Encode inputs
        encoded = self.encoder(x)  # (batch, seq_len, hidden)
        
        # Initialize hidden state
        h0 = encoded[:, 0, :]  # Use first timestep as initial condition
        
        # Define time points for integration
        if timestamps is not None:
            t = timestamps
        else:
            t = torch.linspace(0, 1, seq_len, device=x.device)
        
        # Create ODE wrapper that includes input
        class ODEFuncWithInput(nn.Module):
            def __init__(self, ode_func, encoded_seq):
                super().__init__()
                self.ode_func = ode_func
                self.encoded_seq = encoded_seq
                
            def forward(self, t, state):
                # Interpolate input at time t
                idx = int(t * (self.encoded_seq.shape[1] - 1))
                idx = min(idx, self.encoded_seq.shape[1] - 1)
                inputs = self.encoded_seq[:, idx, :]
                return self.ode_func(t, state, inputs)
        
        ode_with_input = ODEFuncWithInput(self.ode_func, encoded)
        
        # Solve ODE
        if HAS_TORCHDIFFEQ:
            integrator = odeint_adjoint if self.use_adjoint else odeint
            trajectory = integrator(
                ode_with_input, h0, t,
                method=self.solver_method,
                rtol=self.rtol,
                atol=self.atol,
            )  # (time, batch, hidden)
            
            trajectory = trajectory.permute(1, 0, 2)  # (batch, time, hidden)
        else:
            # Fallback: Simple Euler integration
            trajectory = self._euler_integrate(ode_with_input, h0, t)
        
        if return_trajectory:
            # Decode entire trajectory
            return self.decoder(trajectory)
        else:
            # Decode only final state
            final_state = trajectory[:, -1, :]
            return self.decoder(final_state)
    
    def _euler_integrate(self, ode_func, h0, t):
        """Simple Euler integration fallback"""
        batch_size = h0.shape[0]
        hidden_size = h0.shape[1]
        
        trajectory = [h0]
        h = h0
        
        for i in range(1, len(t)):
            dt = t[i] - t[i-1]
            dhdt = ode_func(t[i-1], h)
            h = h + dt * dhdt
            trajectory.append(h)
        
        return torch.stack(trajectory, dim=1)
    
    def adapt_online(self, x: torch.Tensor, y: torch.Tensor,
                     lr: Optional[float] = None) -> float:
        """
        Perform online adaptation with a single sample.
        
        This is what makes the network "liquid" - it can learn
        continuously from streaming data without full retraining.
        
        Args:
            x: Input sample (1, seq_len, input_size)
            y: Target output (1, output_size)
            lr: Learning rate for adaptation
            
        Returns:
            Loss value
        """
        if lr is None:
            lr = self.config.adapt_rate
        
        self.train()
        
        # Forward pass
        pred = self(x)
        loss = nn.functional.mse_loss(pred, y)
        
        # Compute gradients
        loss.backward()
        
        # Update only time constants and modulation (fast adaptation)
        with torch.no_grad():
            if self.ode_func.tau.grad is not None:
                self.ode_func.tau -= lr * self.ode_func.tau.grad
                self.ode_func.tau.grad.zero_()
            
            if self.ode_func.sigma.grad is not None:
                self.ode_func.sigma -= lr * self.ode_func.sigma.grad
                self.ode_func.sigma.grad.zero_()
        
        self.adaptation_step += 1
        return loss.item()
    
    def update_statistics(self, x: torch.Tensor, momentum: float = 0.1):
        """Update running statistics for input normalization"""
        with torch.no_grad():
            batch_mean = x.mean(dim=(0, 1))
            batch_var = x.var(dim=(0, 1))
            
            self.running_mean = (1 - momentum) * self.running_mean + momentum * batch_mean
            self.running_var = (1 - momentum) * self.running_var + momentum * batch_var
    
    def normalize_input(self, x: torch.Tensor) -> torch.Tensor:
        """Normalize input using running statistics"""
        return (x - self.running_mean) / (torch.sqrt(self.running_var) + 1e-6)


class CfCWrapper(nn.Module):
    """
    Wrapper for Neural Circuit Policies' Closed-form Continuous-time (CfC) model.
    
    CfC is the state-of-the-art liquid neural network that has a closed-form
    solution, making it faster than ODE-based approaches while maintaining
    continuous-time dynamics.
    """
    
    def __init__(self, config: LiquidNNConfig):
        super().__init__()
        self.config = config
        
        if not HAS_NCPS:
            raise ImportError("ncps package required for CfC. Install with: pip install ncps")
        
        # Create wiring
        wiring = AutoNCP(
            units=config.hidden_size,
            output_size=config.output_size,
        )
        
        # Create CfC model
        self.cfc = CfC(
            input_size=config.input_size,
            units=wiring,
            return_sequences=False,
            batch_first=True,
        )
        
    def forward(self, x: torch.Tensor) -> torch.Tensor:
        """
        Args:
            x: Input tensor (batch, seq_len, input_size)
            
        Returns:
            Output tensor (batch, output_size)
        """
        output, _ = self.cfc(x)
        return output


class EnergyPredictor(nn.Module):
    """
    Energy prediction model using Liquid Neural Networks.
    
    Predicts:
    - Load (kW)
    - Voltage (V)
    - Frequency (Hz)
    - Price ($/kWh)
    
    Input features:
    - Historical load
    - Historical voltage
    - Historical frequency
    - Time of day (sin/cos encoded)
    - Day of week (sin/cos encoded)
    - Temperature
    - Solar irradiance
    """
    
    INPUT_FEATURES = [
        'load_kw', 'voltage_v', 'frequency_hz', 
        'time_sin', 'time_cos', 'day_sin', 'day_cos', 'temperature_c'
    ]
    
    OUTPUT_FEATURES = ['load_kw', 'voltage_v', 'frequency_hz', 'price_per_kwh']
    
    def __init__(self, use_cfc: bool = True, hidden_size: int = 64):
        super().__init__()
        
        config = LiquidNNConfig(
            input_size=len(self.INPUT_FEATURES),
            hidden_size=hidden_size,
            output_size=len(self.OUTPUT_FEATURES),
        )
        
        if use_cfc and HAS_NCPS:
            self.model = CfCWrapper(config)
        else:
            self.model = LiquidNeuralNetwork(config)
        
        # Output scaling
        self.output_scale = nn.Parameter(torch.tensor([
            10.0,   # load: 0-100 kW
            10.0,   # voltage: 220-260 V normalized
            0.1,    # frequency: 59.5-60.5 Hz normalized
            0.5,    # price: 0-1 $/kWh
        ]))
        
        self.output_bias = nn.Parameter(torch.tensor([
            5.0,    # load center
            240.0,  # voltage center
            60.0,   # frequency center
            0.15,   # price center
        ]))
        
    def forward(self, x: torch.Tensor) -> torch.Tensor:
        """
        Args:
            x: Input features (batch, seq_len, 8)
            
        Returns:
            Predictions (batch, 4): [load, voltage, frequency, price]
        """
        raw_output = self.model(x)
        return raw_output * self.output_scale + self.output_bias
    
    def predict_with_uncertainty(self, x: torch.Tensor, 
                                  n_samples: int = 10) -> Tuple[torch.Tensor, torch.Tensor]:
        """
        Predict with uncertainty estimation using MC Dropout.
        
        Returns:
            mean: Mean predictions
            std: Standard deviation (uncertainty)
        """
        self.train()  # Enable dropout
        
        predictions = []
        for _ in range(n_samples):
            pred = self(x)
            predictions.append(pred)
        
        predictions = torch.stack(predictions)
        mean = predictions.mean(dim=0)
        std = predictions.std(dim=0)
        
        self.eval()
        return mean, std
    
    @staticmethod
    def encode_time(timestamp: float) -> Tuple[float, float, float, float]:
        """
        Encode timestamp as cyclic features.
        
        Args:
            timestamp: Unix timestamp
            
        Returns:
            (time_sin, time_cos, day_sin, day_cos)
        """
        import datetime
        dt = datetime.datetime.fromtimestamp(timestamp)
        
        # Time of day (0-24 hours)
        hour_frac = (dt.hour + dt.minute / 60) / 24
        time_sin = np.sin(2 * np.pi * hour_frac)
        time_cos = np.cos(2 * np.pi * hour_frac)
        
        # Day of week (0-6)
        day_frac = dt.weekday() / 7
        day_sin = np.sin(2 * np.pi * day_frac)
        day_cos = np.cos(2 * np.pi * day_frac)
        
        return time_sin, time_cos, day_sin, day_cos


class AnomalyDetector(nn.Module):
    """
    Anomaly detection using Liquid NN reconstruction error.
    
    Trains to reconstruct normal patterns. High reconstruction
    error indicates anomaly (e.g., failing compressor, grid fault).
    """
    
    def __init__(self, input_size: int = 8, hidden_size: int = 32):
        super().__init__()
        
        config = LiquidNNConfig(
            input_size=input_size,
            hidden_size=hidden_size,
            output_size=input_size,  # Reconstruct input
        )
        
        self.encoder = LiquidNeuralNetwork(config)
        self.threshold = nn.Parameter(torch.tensor(0.1), requires_grad=False)
        
    def forward(self, x: torch.Tensor) -> Tuple[torch.Tensor, torch.Tensor]:
        """
        Args:
            x: Input sequence (batch, seq_len, input_size)
            
        Returns:
            reconstruction: Reconstructed sequence
            anomaly_score: Per-sample anomaly scores
        """
        reconstruction = self.encoder(x, return_trajectory=True)
        
        # Compute reconstruction error
        error = (x - reconstruction) ** 2
        anomaly_score = error.mean(dim=(1, 2))  # Mean over time and features
        
        return reconstruction, anomaly_score
    
    def is_anomaly(self, x: torch.Tensor) -> Tuple[torch.Tensor, torch.Tensor]:
        """
        Detect if input contains anomaly.
        
        Returns:
            is_anomaly: Boolean tensor
            score: Anomaly score
        """
        _, score = self(x)
        return score > self.threshold, score
    
    def update_threshold(self, scores: torch.Tensor, percentile: float = 99.0):
        """Update threshold based on normal data distribution"""
        with torch.no_grad():
            self.threshold.fill_(torch.quantile(scores, percentile / 100.0))


def create_energy_predictor(device: str = 'cpu') -> EnergyPredictor:
    """Factory function to create energy predictor"""
    model = EnergyPredictor(use_cfc=HAS_NCPS)
    return model.to(device)


def create_anomaly_detector(device: str = 'cpu') -> AnomalyDetector:
    """Factory function to create anomaly detector"""
    model = AnomalyDetector()
    return model.to(device)


# Export main classes
__all__ = [
    'LiquidNNConfig',
    'LiquidNeuralNetwork', 
    'CfCWrapper',
    'EnergyPredictor',
    'AnomalyDetector',
    'ODESolver',
    'create_energy_predictor',
    'create_anomaly_detector',
]
