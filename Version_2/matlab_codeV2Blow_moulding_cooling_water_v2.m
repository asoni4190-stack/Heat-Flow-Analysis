%% Blow Moulding - Cooling Water Calculator (v2: Batch Cooling Model)
% Matches Blow_Moulding_Cooling_Water_Calculator_v2.xlsx
%
% CHANGE FROM v1 (only change in concept):
%   v1: plastic flows continuously      -> Q = m_dot_p * Cp_p * (T_i - T_f)        [W]
%   v2: fixed plastic batch in mould    -> E = m_p * Cp_p * (T_i - T_f)            [J]
%                                          Q_avg = E / t_cool                       [W]
% Everything on the water side (wet-bulb, tower outlet, available dT,
% water flow) is unchanged.
%
% Assumption: a constant AVERAGE heat-transfer rate over the cooling time.
% The real instantaneous rate is higher at the start and falls as the
% plastic cools; Q_avg is the time-average of that curve.

clear; clc;

%% ---------------- VARIABLE INPUTS ----------------
m_p    = 5;      % Plastic batch mass in mould          [kg]   (v1: m_dot_p = 0.02 kg/s)
T_amb  = 35;     % Ambient dry-bulb temperature         [degC]
RH     = 50;     % Relative humidity                    [%]

%% ---------------- FIXED PROCESS / DESIGN ASSUMPTIONS ----------------
Cp_p       = 2000;   % Plastic specific heat               [J/kg.K]
T_i        = 220;    % Initial plastic temperature         [degC]
T_f        = 80;     % Final plastic temperature (eject)   [degC]
t_cool_min = 5;      % Cooling time                        [min]
Cp_w       = 4180;   % Water specific heat                 [J/kg.K]
approach   = 4;      % Cooling tower approach              [degC]
T_ret_max  = 40;     % Max mould return-water temperature  [degC] (illustrative, to be validated)
rho_w      = 1000;   % Water density (approx.)             [kg/m^3]

%% ---------------- WATER SIDE (unchanged from v1) ----------------
T_wb      = stull_wetbulb(T_amb, RH);   % Wet-bulb temperature        [degC]
T_tower   = T_wb + approach;            % Tower cold-water outlet     [degC]
dT_avail  = T_ret_max - T_tower;        % Available water temp. rise  [degC]

%% ---------------- PLASTIC SIDE (CHANGED: mass flow -> batch mass) ----------------
t_cool  = t_cool_min * 60;              % Cooling time                [s]
E_p     = m_p * Cp_p * (T_i - T_f);     % Total heat per batch        [J]
Q_avg   = E_p / t_cool;                 % Average heat-transfer rate  [W]
% v1 equivalent (no longer used):
% Q = m_dot_p * Cp_p * (T_i - T_f);

%% ---------------- REQUIRED COOLING WATER ----------------
if dT_avail > 0
    m_dot_w   = Q_avg / (Cp_w * dT_avail);      % Water mass flow     [kg/s]
    V_dot_w   = m_dot_w * 60 * 1000 / rho_w;    % Water flow          [L/min]
    V_batch   = V_dot_w * t_cool_min;           % Water per batch     [L]
    check_msg = 'FEASIBLE by this simplified heat-balance check.';
else
    m_dot_w = NaN; V_dot_w = NaN; V_batch = NaN;
    check_msg = 'NOT FEASIBLE: tower supply temperature >= max return-water limit.';
end

%% ---------------- RESULTS ----------------
Parameter = {'Wet-bulb temperature (Stull)'; 'Cooling tower cold-water outlet'; ...
             'Maximum mould return-water temperature'; 'Available water temperature rise'; ...
             'Total heat to remove per batch'; 'Cooling time'; ...
             'Average heat-transfer rate'; 'Required water mass flow'; ...
             'Required water flow'; 'Cooling water used per batch'};
Value     = [T_wb; T_tower; T_ret_max; dT_avail; E_p/1e6; t_cool; ...
             Q_avg/1000; m_dot_w; V_dot_w; V_batch];
Unit      = {'degC'; 'degC'; 'degC'; 'degC'; 'MJ'; 's'; 'kW'; 'kg/s'; 'L/min'; 'L'};

results = table(Parameter, Value, Unit);
disp(results);
fprintf('Design check: %s\n\n', check_msg);

%% ---------------- SENSITIVITY: ambient temperature & batch mass ----------------
T_amb_range = 25:1:45;          % [degC], RH held at input value
m_p_range   = [5 10 15];        % [kg]

figure('Name','Cooling water vs ambient temperature');
hold on; grid on;
for k = 1:numel(m_p_range)
    Q_k   = m_p_range(k) * Cp_p * (T_i - T_f) / t_cool;            % [W]
    dT_k  = T_ret_max - (stull_wetbulb(T_amb_range, RH) + approach); % [degC]
    V_k   = Q_k ./ (Cp_w .* dT_k) * 60 * 1000 / rho_w;               % [L/min]
    V_k(dT_k <= 0) = NaN;                                            % infeasible points
    plot(T_amb_range, V_k, 'LineWidth', 1.5, ...
         'DisplayName', sprintf('%g kg batch', m_p_range(k)));
end
xlabel('Ambient dry-bulb temperature [\circC]');
ylabel('Required cooling water flow [L/min]');
title(sprintf('Batch cooling: %g min, RH = %g%%, T_{return,max} = %g\\circC', ...
      t_cool_min, RH, T_ret_max));
legend('Location','northwest');
hold off;

%% ---------------- LOCAL FUNCTION ----------------
function T_wb = stull_wetbulb(T, RH)
% Stull (2011) wet-bulb approximation. T in degC, RH in %.
% Valid approx. -20 to 50 degC and 5 to 99 % RH.
T_wb = T .* atan(0.151977 .* sqrt(RH + 8.313659)) + atan(T + RH) ...
     - atan(RH - 1.676331) + 0.00391838 .* RH.^1.5 .* atan(0.023101 .* RH) ...
     - 4.686035;
end
