
% 1. Motor & Load Parameters
P_rated   = 25000;      % Rated output power [W]
Va_nom    = 400;        % Rated armature voltage [V]
Vf        = 240;        % Field supply voltage [V]
Rf        = 120;        % Field resistance [Ohm]
If_nom    = Vf / Rf;    % Rated field current [A]
N_nom     = 1500;       % Rated speed [rpm]
Ra        = 0.32;       % Armature resistance [Ohm]
Kphi_nom  = 2.35;       % Rated machine constant [V*s/rad]
T_loss    = 4.2;        % Rotational loss torque [N*m]
J_eq      = 1.85;       % Equivalent moment of inertia [kg*m^2]

% Quadratic Load Torque Parameters: T_load(w) = T0 + k_load * w^2
T0        = 15.0;       % Breakaway torque [N*m]
k_load    = 5.65e-3;    % Aerodynamic load coefficient [N*m*s^2/rad^2]

% 2. Nominal Reference Calculations
w_nom      = 2 * pi * N_nom / 60;
T_out_nom  = P_rated / w_nom;
T_ind_nom  = T_out_nom + T_loss;
Ia_rated   = T_ind_nom / Kphi_nom;
Ea_nom     = Kphi_nom * w_nom;

% 3. Design of 3-Step Armature Starting Resistors (Exact Geometric Progression)
n_steps = 3;
Ia_max  = 2.0 * Ia_rated;
R_tot1  = Va_nom / Ia_max;

lambda  = (Ra / R_tot1)^(1 / n_steps);   % Exact ratio for 3 external stages
Ia_min  = lambda * Ia_max;

R_tot2  = lambda * R_tot1;
R_tot3  = (lambda^2) * R_tot1;

R1 = R_tot1 - R_tot2;
R2 = R_tot2 - R_tot3;
R3 = R_tot3 - Ra;

fprintf('=== 1. 3-STEP STARTER DESIGN ===\n');
fprintf('Rated Armature Current (Ia_rated) : %.2f A\n', Ia_rated);
fprintf('Max / Min Start Current           : %.2f A / %.2f A (lambda = %.4f)\n', Ia_max, Ia_min, lambda);
fprintf('Starter Sections (R1, R2, R3)     : %.3f Ohm, %.3f Ohm, %.3f Ohm\n\n', R1, R2, R3);

%% FIGURE 1: Torque-Speed Operating Envelope & Nonlinear Load Intersection
w_vec = linspace(0, 210, 400);
N_vec = w_vec * 60 / (2 * pi);

T_motor_400 = Kphi_nom * (Va_nom - Kphi_nom * w_vec) / Ra;
T_motor_300 = Kphi_nom * (300    - Kphi_nom * w_vec) / Ra;
T_motor_200 = Kphi_nom * (200    - Kphi_nom * w_vec) / Ra;
Kphi_fw     = 0.80 * Kphi_nom;
T_motor_fw  = Kphi_fw  * (Va_nom - Kphi_fw  * w_vec) / Ra;
T_load_tot  = T0 + k_load * (w_vec.^2) + T_loss;

find_eq = @(Va_val, Kp_val) fzero(@(w) (Kp_val*(Va_val - Kp_val*w)/Ra) - (T0 + k_load*w^2 + T_loss), 120);
w_eq_400 = find_eq(400, Kphi_nom);
w_eq_300 = find_eq(300, Kphi_nom);
w_eq_200 = find_eq(200, Kphi_nom);
w_eq_fw  = find_eq(400, Kphi_fw);

f1 = figure('Color', 'w', 'Name', 'Figure 1 - Torque-Speed Envelope');
try theme(f1, 'light'); catch; end
plot(T_motor_400, N_vec, 'b-',  'LineWidth', 2); hold on;
plot(T_motor_300, N_vec, 'c--', 'LineWidth', 1.8);
plot(T_motor_200, N_vec, 'g-.', 'LineWidth', 1.8);
plot(T_motor_fw,  N_vec, 'm-',  'LineWidth', 2);
plot(T_load_tot,  N_vec, 'k-',  'LineWidth', 2.4);

plot(T0 + k_load*w_eq_400^2 + T_loss, w_eq_400*60/(2*pi), 'bo', 'MarkerSize', 8, 'MarkerFaceColor', 'b');
plot(T0 + k_load*w_eq_300^2 + T_loss, w_eq_300*60/(2*pi), 'cs', 'MarkerSize', 8, 'MarkerFaceColor', 'c');
plot(T0 + k_load*w_eq_200^2 + T_loss, w_eq_200*60/(2*pi), 'gd', 'MarkerSize', 8, 'MarkerFaceColor', 'g');
plot(T0 + k_load*w_eq_fw^2  + T_loss, w_eq_fw*60/(2*pi),  'mp', 'MarkerSize', 9, 'MarkerFaceColor', 'm');

xlim([0, 350]); ylim([0, 2000]); grid on;
xlabel('Electromagnetic Torque T_{ind} (N\cdotm)', 'FontWeight', 'bold');
ylabel('Rotor Speed N (rpm)', 'FontWeight', 'bold');
title('Figure 1: DC Motor Speed-Torque Envelope & Pump Load Intersection', 'FontWeight', 'bold');
legend('V_a = 400 V (Rated Flux)', 'V_a = 300 V (Rated Flux)', 'V_a = 200 V (Rated Flux)', ...
       'V_a = 400 V (80% Field Weakening)', 'Total Load Curve (T_{load} + T_{loss})', ...
       sprintf('Eq. 400V (%.0f rpm)', w_eq_400*60/(2*pi)), ...
       sprintf('Eq. 300V (%.0f rpm)', w_eq_300*60/(2*pi)), ...
       sprintf('Eq. 200V (%.0f rpm)', w_eq_200*60/(2*pi)), ...
       sprintf('Eq. FW (%.0f rpm)',   w_eq_fw*60/(2*pi)), 'Location', 'northeast');

%% FIGURE 2: Multi-Step Starter Current-Speed Sawtooth Trajectory
N_s1 = linspace(0, (Va_nom - Ia_min*R_tot1)/Kphi_nom * 60/(2*pi), 50);
I_s1 = (Va_nom - Kphi_nom*(N_s1*2*pi/60)) / R_tot1;

N_s2 = linspace(N_s1(end), (Va_nom - Ia_min*R_tot2)/Kphi_nom * 60/(2*pi), 50);
I_s2 = (Va_nom - Kphi_nom*(N_s2*2*pi/60)) / R_tot2;

N_s3 = linspace(N_s2(end), (Va_nom - Ia_min*R_tot3)/Kphi_nom * 60/(2*pi), 50);
I_s3 = (Va_nom - Kphi_nom*(N_s3*2*pi/60)) / R_tot3;

N_s4 = linspace(N_s3(end), w_eq_400*60/(2*pi), 80);
I_s4 = (Va_nom - Kphi_nom*(N_s4*2*pi/60)) / Ra;

f2 = figure('Color', 'w', 'Name', 'Figure 2 - 3-Step Starter Characteristic');
try theme(f2, 'light'); catch; end
plot(N_s1, I_s1, 'r-', 'LineWidth', 2.2); hold on;
plot([N_s1(end) N_s1(end)], [I_s1(end) I_s2(1)], 'r--', 'LineWidth', 1.4);
plot(N_s2, I_s2, 'b-', 'LineWidth', 2.2);
plot([N_s2(end) N_s2(end)], [I_s2(end) I_s3(1)], 'b--', 'LineWidth', 1.4);
plot(N_s3, I_s3, 'm-', 'LineWidth', 2.2);
plot([N_s3(end) N_s3(end)], [I_s3(end) I_s4(1)], 'm--', 'LineWidth', 1.4);
plot(N_s4, I_s4, 'k-', 'LineWidth', 2.2);

yline(Ia_max, 'k:', sprintf('I_{a,max} = %.1f A', Ia_max), 'LineWidth', 1.5, 'LabelHorizontalAlignment', 'left');
yline(Ia_min, 'k:', sprintf('I_{a,min} = %.1f A', Ia_min), 'LineWidth', 1.5, 'LabelHorizontalAlignment', 'left');
grid on; ylim([0, 160]);
xlabel('Motor Speed N (rpm)', 'FontWeight', 'bold');
ylabel('Armature Current I_a (A)', 'FontWeight', 'bold');
title('Figure 2: Armature Current Trajectory During 3-Step Resistance Starting', 'FontWeight', 'bold');
legend('Step 1 (R_a + R_1 + R_2 + R_3)', 'Cutout R_1', 'Step 2 (R_a + R_2 + R_3)', ...
       'Cutout R_2', 'Step 3 (R_a + R_3)', 'Cutout R_3', 'Full Voltage (R_a only)', 'Location', 'southeast');

%% FIGURE 3: Efficiency & Power Loss Breakdown vs. Armature Current
Ia_range = linspace(10, 95, 200);
w_op     = (Va_nom - Ia_range * Ra) / Kphi_nom;
P_cu_arm = (Ia_range.^2) * Ra;
P_cu_fld = Vf * If_nom * ones(size(Ia_range));
P_rot    = T_loss * w_op;
P_in     = Va_nom * Ia_range + P_cu_fld;
P_out    = P_in - P_cu_arm - P_cu_fld - P_rot;
Eff      = (P_out ./ P_in) * 100;

[eff_max, idx_max] = max(Eff);
Ia_opt = Ia_range(idx_max);
fprintf('=== 2. EFFICIENCY OPTIMIZATION ===\n');
fprintf('Max Efficiency (eta_max)          : %.2f %% at Ia = %.2f A\n\n', eff_max, Ia_opt);

f3 = figure('Color', 'w', 'Name', 'Figure 3 - Efficiency & Losses');
try theme(f3, 'light'); catch; end
yyaxis left
plot(Ia_range, Eff, 'b-', 'LineWidth', 2.3); hold on;
plot(Ia_opt, eff_max, 'bo', 'MarkerSize', 8, 'MarkerFaceColor', 'b');
ylabel('Motor Efficiency \eta (%)', 'FontWeight', 'bold');
ylim([60, 95]);

yyaxis right
plot(Ia_range, P_cu_arm/1000, 'r--', 'LineWidth', 1.8); hold on;
plot(Ia_range, (P_cu_fld + P_rot)/1000, 'g-.', 'LineWidth', 1.8);
ylabel('Power Losses (kW)', 'FontWeight', 'bold');
ylim([0, 3.5]);

grid on;
xlabel('Armature Current I_a (A)', 'FontWeight', 'bold');
title('Figure 3: Efficiency & Loss Breakdown vs. Armature Current', 'FontWeight', 'bold');
legend(sprintf('Efficiency (Peak %.2f%% @ %.1f A)', eff_max, Ia_opt), 'Optimal Point', ...
       'Armature Copper Loss (I_a^2 R_a)', 'Constant Losses (P_f + P_{rot})', 'Location', 'south');

%% FIGURE 4: Time-Domain Transient Run-Up Simulation (Euler Integration)
dt = 0.001;
t_vec = 0:dt:6.0;
w_t = zeros(size(t_vec));
Ia_t = zeros(size(t_vec));
stage = 1;

for k = 1:length(t_vec)-1
    if stage == 1
        R_curr = R_tot1;
    elseif stage == 2
        R_curr = R_tot2;
    elseif stage == 3
        R_curr = R_tot3;
    else
        R_curr = Ra;
    end
    
    Ia_k = (Va_nom - Kphi_nom * w_t(k)) / R_curr;
    Ia_t(k) = Ia_k;
    
    % Switch starter contactor when current drops to Ia_min
    if stage < 4 && Ia_k <= Ia_min && k > 10
        stage = stage + 1;
    end
    
    T_em = Kphi_nom * Ia_k;
    T_ld = T0 + k_load * (w_t(k)^2) + T_loss;
    dw_dt = (T_em - T_ld) / J_eq;
    w_t(k+1) = w_t(k) + dw_dt * dt;
end
Ia_t(end) = (Va_nom - Kphi_nom * w_t(end)) / Ra;
N_t = w_t * 60 / (2 * pi);

f4 = figure('Color', 'w', 'Name', 'Figure 4 - Transient Run-Up Response');
try theme(f4, 'light'); catch; end
subplot(2,1,1);
plot(t_vec, N_t, 'b-', 'LineWidth', 2); grid on;
ylabel('Speed N (rpm)', 'FontWeight', 'bold');
title('Figure 4: Transient Acceleration & Current Switching Response', 'FontWeight', 'bold');
ylim([0, 1700]);

subplot(2,1,2);
plot(t_vec, Ia_t, 'r-', 'LineWidth', 1.8); hold on;
yline(Ia_max, 'k--', sprintf('I_{a,max} = %.1f A', Ia_max), 'LineWidth', 1.2);
yline(Ia_min, 'k:',  sprintf('I_{a,min} = %.1f A', Ia_min), 'LineWidth', 1.2);
grid on;
xlabel('Time t (seconds)', 'FontWeight', 'bold');
ylabel('Armature Current I_a (A)', 'FontWeight', 'bold');
ylim([0, 160]);


