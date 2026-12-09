
# DC Motor 3-Step Starter Design & Dynamic Analysis

This MATLAB project models a **25 kW, 400 V separately excited DC motor** driving a quadratic (aerodynamic/pump) load and designs a **3-step armature starting resistor** network using exact geometric progression[cite: 1].

## Features & Generated Plots
* **3-Step Starter Sizing:** Calculates external resistance sections ($R_1, R_2, R_3$) to limit peak starting current to $2 \times I_{a,\text{rated}}$[cite: 1].
* **Figure 1 — Torque-Speed Envelope:** Plots motor operating characteristics across different armature voltages ($400\text{ V}, 300\text{ V}, 200\text{ V}$) and $80\%$ field weakening, highlighting equilibrium intersections with the nonlinear load curve[cite: 1].
* **Figure 2 — Armature Current Trajectory:** Visualizes the sawtooth current switching profile ($I_{a,\max}$ to $I_{a,\min}$) across all three starter stages[cite: 1].
* **Figure 3 — Efficiency & Power Losses:** Analyzes motor efficiency ($\eta$) alongside armature copper losses ($I_a^2 R_a$) and constant losses ($P_f + P_{\text{rot}}$)[cite: 1].
* **Figure 4 — Transient Run-Up Simulation:** Uses Euler integration ($\Delta t = 1\text{ ms}$) to simulate rotor speed acceleration $N(t)$ and contactor switching currents $I_a(t)$ over $6\text{ seconds}$[cite: 1].

## How to Run
1. Open MATLAB and navigate to the repository folder.
2. Run `dc_motor_starter_analysis.m` to print calculated parameters to the Command Window and generate all 4 figures.
