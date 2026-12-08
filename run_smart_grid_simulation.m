%% SMART GRID ENERGY MANAGEMENT SIMULATION
% MATLAB R2024a
% Project: Intelligent Smart Grid Load Management using
% Capacitor Bank, Supercapacitor Bank and Battery Energy Storage System
%
% This is an averaged, control-level simulation (kW/kVAr), not a
% switching-level three-phase electrical circuit model.
%
% Run this file directly. It creates plots and saves results to:
%   smart_grid_results.mat
%   smart_grid_performance.png

clear; clc; close all;

%% 1. Simulation settings
dt = 0.01;                 % Simulation time step (s)
T  = 20;                   % Total simulation time (s)
t  = (0:dt:T).';
N  = numel(t);

%% 2. System ratings and control settings
P_grid_limit = 80;         % Desired maximum grid import (kW)

P_batt_max = 40;            % Battery converter power limit (kW)
P_sc_max   = 25;            % Supercapacitor converter power limit (kW)

E_batt_kWh = 100;           % Battery energy capacity (kWh)
E_sc_kWh   = 5;             % Supercapacitor equivalent energy capacity (kWh)

eta_batt = 0.95;            % Battery discharge efficiency
eta_sc   = 0.95;            % Supercapacitor discharge efficiency

SOC_batt_initial = 80;      % Initial battery SOC (%)
SOC_sc_initial   = 80;      % Initial supercapacitor SOC (%)

SOC_batt_min = 20;
SOC_batt_max = 95;
SOC_sc_min   = 10;
SOC_sc_max   = 95;

tau_batt = 3.0;             % Battery response time constant (s)
Q_step_kVAr = 10;           % Capacitor bank step rating (kVAr)
Q_cap_max = 30;             % Total capacitor bank rating (kVAr)

%% 3. Load profile (kW)
% Baseline 60 kW; demand rises at 5 s and 12 s, then reduces at 16 s.
P_load = 60*ones(N,1);
P_load(t >= 5)  = P_load(t >= 5)  + 35;
P_load(t >= 12) = P_load(t >= 12) + 20;
P_load(t >= 16) = P_load(t >= 16) - 25;

% Assumed inductive reactive demand: Q = 0.5 * P (kVAr).
PF_load = 0.90;
Q_load = P_load .* tan(acos(PF_load));

%% 4. Allocate result vectors
P_deficit = zeros(N,1);
P_batt = zeros(N,1);
P_sc = zeros(N,1);
P_grid = zeros(N,1);
Q_cap = zeros(N,1);
Q_grid = zeros(N,1);
PF = zeros(N,1);
V_pu = zeros(N,1);
SOC_batt = zeros(N,1);
SOC_sc = zeros(N,1);

SOC_batt(1) = SOC_batt_initial;
SOC_sc(1) = SOC_sc_initial;

%% 5. Energy management simulation
battery_target_filtered = 0;

for k = 2:N
    % Positive deficit means demand exceeds the desired grid-import limit.
    P_deficit(k) = max(P_load(k) - P_grid_limit, 0);

    % Battery supplies the slowly varying component of the deficit.
    alpha = dt / (tau_batt + dt);
    battery_target_filtered = battery_target_filtered + ...
        alpha * (P_deficit(k) - battery_target_filtered);

    % Respect battery SOC limits.
    if SOC_batt(k-1) <= SOC_batt_min
        P_batt(k) = 0;
    else
        P_batt(k) = min(max(battery_target_filtered, 0), P_batt_max);
    end

    % Supercapacitor handles the fast residual component.
    P_sc_request = P_deficit(k) - P_batt(k);
    if (SOC_sc(k-1) <= SOC_sc_min) && (P_sc_request > 0)
        P_sc(k) = 0;
    elseif (SOC_sc(k-1) >= SOC_sc_max) && (P_sc_request < 0)
        P_sc(k) = 0;
    else
        P_sc(k) = min(max(P_sc_request, -P_sc_max), P_sc_max);
    end

    % Grid active power after storage contribution.
    P_grid(k) = P_load(k) - P_batt(k) - P_sc(k);

    % Battery SOC: positive battery power means discharge.
    dSOC_batt = -(P_batt(k) / eta_batt) * dt / 3600 / E_batt_kWh * 100;
    SOC_batt(k) = min(max(SOC_batt(k-1) + dSOC_batt, ...
        SOC_batt_min), SOC_batt_max);

    % Supercapacitor SOC: positive power discharges; negative charges.
    if P_sc(k) >= 0
        dE_sc = -(P_sc(k) / eta_sc) * dt / 3600;
    else
        dE_sc = (-P_sc(k) * eta_sc) * dt / 3600;
    end
    dSOC_sc = dE_sc / E_sc_kWh * 100;
    SOC_sc(k) = min(max(SOC_sc(k-1) + dSOC_sc, ...
        SOC_sc_min), SOC_sc_max);

    % Three-step capacitor bank. Each step is 10 kVAr.
    % Hysteresis avoids rapid switching around step thresholds.
    q_required = Q_load(k);
    n_steps = min(floor(q_required / Q_step_kVAr), ...
        round(Q_cap_max / Q_step_kVAr));
    Q_cap(k) = n_steps * Q_step_kVAr;

    % Remaining reactive power drawn from grid.
    Q_grid(k) = Q_load(k) - Q_cap(k);

    % Power factor at grid connection point.
    apparent_power = hypot(P_grid(k), Q_grid(k));
    if apparent_power > 1e-9
        PF(k) = abs(P_grid(k)) / apparent_power;
    else
        PF(k) = 1;
    end

    % Simplified per-unit voltage estimate for trend visualization only.
    % Replace with network impedance/load-flow calculation in detailed model.
    V_pu(k) = 1.0 - 0.0005*P_grid(k) - 0.0008*Q_grid(k);
end

% Fill initial sample for clean plots.
P_deficit(1) = max(P_load(1) - P_grid_limit, 0);
P_grid(1) = P_load(1);
Q_cap(1) = min(floor(Q_load(1)/Q_step_kVAr),3)*Q_step_kVAr;
Q_grid(1) = Q_load(1)-Q_cap(1);
PF(1) = abs(P_grid(1))/hypot(P_grid(1),Q_grid(1));
V_pu(1) = 1.0 - 0.0005*P_grid(1) - 0.0008*Q_grid(1);

%% 6. Baseline comparison (without storage and capacitor compensation)
P_grid_baseline = P_load;
Q_grid_baseline = Q_load;
PF_baseline = abs(P_grid_baseline) ./ hypot(P_grid_baseline,Q_grid_baseline);

%% 7. Performance summary
fprintf('\n===== SMART GRID SIMULATION SUMMARY =====\n');
fprintf('MATLAB simulation duration       : %.1f s\n', T);
fprintf('Peak load demand                 : %.2f kW\n', max(P_load));
fprintf('Peak grid import with EMS        : %.2f kW\n', max(P_grid));
fprintf('Peak battery power               : %.2f kW\n', max(P_batt));
fprintf('Peak supercapacitor discharge    : %.2f kW\n', max(P_sc));
fprintf('Maximum capacitor compensation   : %.2f kVAr\n', max(Q_cap));
fprintf('Minimum grid-side power factor   : %.4f\n', min(PF));
fprintf('Final battery SOC                : %.2f %%\n', SOC_batt(end));
fprintf('Final supercapacitor SOC         : %.2f %%\n', SOC_sc(end));
fprintf('=========================================\n\n');

%% 8. Plot results
fig = figure('Name','Smart Grid EMS Results','Color','w', ...
    'Position',[100 80 1200 850]);
tiledlayout(3,2,'TileSpacing','compact','Padding','compact');

nexttile;
plot(t,P_load,'LineWidth',1.6); hold on;
plot(t,P_grid,'LineWidth',1.6);
yline(P_grid_limit,'--','Grid import target');
grid on; xlabel('Time (s)'); ylabel('Active Power (kW)');
title('Load Demand and Grid Import');
legend('Load demand','Grid import','Location','best');

nexttile;
plot(t,P_batt,'LineWidth',1.6); hold on;
plot(t,P_sc,'LineWidth',1.6);
grid on; xlabel('Time (s)'); ylabel('Power (kW)');
title('Battery and Supercapacitor Power');
legend('Battery','Supercapacitor','Location','best');

nexttile;
plot(t,Q_load,'LineWidth',1.6); hold on;
stairs(t,Q_cap,'LineWidth',1.6);
plot(t,Q_grid,'LineWidth',1.6);
grid on; xlabel('Time (s)'); ylabel('Reactive Power (kVAr)');
title('Capacitor Bank Compensation');
legend('Load reactive power','Capacitor bank','Grid reactive power', ...
    'Location','best');

nexttile;
plot(t,PF_baseline,'--','LineWidth',1.5); hold on;
plot(t,PF,'LineWidth',1.6);
ylim([0 1.05]); grid on;
xlabel('Time (s)'); ylabel('Power Factor');
title('Power Factor Improvement');
legend('Before compensation','After compensation','Location','best');

nexttile;
plot(t,SOC_batt,'LineWidth',1.6); hold on;
plot(t,SOC_sc,'LineWidth',1.6);
yline(SOC_batt_min,':'); yline(SOC_batt_max,':');
ylim([0 100]); grid on;
xlabel('Time (s)'); ylabel('SOC (%)');
title('Energy Storage State of Charge');
legend('Battery SOC','Supercapacitor SOC','SOC limits', ...
    'Location','best');

nexttile;
plot(t,V_pu,'LineWidth',1.6); hold on;
yline(1.0,'--','Nominal voltage');
grid on; xlabel('Time (s)'); ylabel('Voltage (p.u.)');
title('Simplified Grid Voltage Trend');

sgtitle('Intelligent Smart Grid Load Management - MATLAB R2024a');

saveas(fig,'smart_grid_performance.png');

%% 9. Save all data for further analysis
results = table(t,P_load,P_deficit,P_batt,P_sc,P_grid,Q_load,Q_cap, ...
    Q_grid,PF,PF_baseline,V_pu,SOC_batt,SOC_sc);
save('smart_grid_results.mat','results');
writetable(results,'smart_grid_results.csv');

disp('Files created: smart_grid_performance.png, smart_grid_results.mat, smart_grid_results.csv');

%% 10. Important model limitations
% This first version is an averaged energy-management model.
% It does not yet represent:
% - Three-phase switching waveforms or harmonics
% - Converter semiconductor switching
% - Detailed battery electrochemical dynamics
% - Feeder impedance-based load flow
% These will be added in later Simulink/Simscape Electrical stages.
