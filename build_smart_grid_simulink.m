%% BUILD A SIMULINK CONTROL-LEVEL MODEL
% MATLAB R2024a
% Run after opening MATLAB. This creates smart_grid_ems.slx.
%
% The model is an averaged/control-level demonstration using standard
% Simulink blocks. It is not yet a switching-level electrical network.

clear; clc;

mdl = 'smart_grid_ems';
if bdIsLoaded(mdl)
    close_system(mdl,0);
end
new_system(mdl);
open_system(mdl);
set_param(mdl,'StopTime','20','Solver','ode45');

% Helper to add a block with position.
add_block('simulink/Sources/Constant',[mdl '/Base Load 60 kW'], ...
    'Value','60','Position',[40 80 105 110]);
add_block('simulink/Sources/Step',[mdl '/Load Step 1 +35 kW'], ...
    'Time','5','Before','0','After','35','Position',[40 145 105 175]);
add_block('simulink/Sources/Step',[mdl '/Load Step 2 +20 kW'], ...
    'Time','12','Before','0','After','20','Position',[40 210 105 240]);
add_block('simulink/Sources/Step',[mdl '/Load Step 3 -25 kW'], ...
    'Time','16','Before','0','After','-25','Position',[40 275 105 305]);

add_block('simulink/Math Operations/Sum',[mdl '/Total Load'], ...
    'Inputs','++++','Position',[165 145 195 235]);

add_block('simulink/Sources/Constant',[mdl '/Grid Import Limit 80 kW'], ...
    'Value','80','Position',[165 345 225 375]);
add_block('simulink/Math Operations/Sum',[mdl '/Load Minus Grid Limit'], ...
    'Inputs','+-','Position',[280 175 310 225]);
add_block('simulink/Discontinuities/Saturation',[mdl '/Positive Deficit'], ...
    'UpperLimit','100','LowerLimit','0','Position',[365 180 420 220]);

% Battery: low-pass response to the sustained overload component.
add_block('simulink/Continuous/Transfer Fcn',[mdl '/Battery Low Pass'], ...
    'Numerator','1','Denominator','[3 1]','Position',[485 95 570 135]);
add_block('simulink/Discontinuities/Saturation',[mdl '/Battery Power Limit'], ...
    'UpperLimit','40','LowerLimit','0','Position',[625 95 690 135]);

% Supercapacitor: fast residual deficit after battery contribution.
add_block('simulink/Math Operations/Sum',[mdl '/Residual for Supercapacitor'], ...
    'Inputs','+-','Position',[625 190 655 240]);
add_block('simulink/Discontinuities/Saturation',[mdl '/Supercapacitor Power Limit'], ...
    'UpperLimit','25','LowerLimit','-25','Position',[715 195 790 235]);

% Grid power = load - battery - supercapacitor.
add_block('simulink/Math Operations/Sum',[mdl '/Grid Active Power'], ...
    'Inputs','+--','Position',[900 130 930 210]);

% Reactive power approximation and capacitor bank steps.
add_block('simulink/Math Operations/Gain',[mdl '/Load Q Approximation 0.5'], ...
    'Gain','0.5','Position',[280 390 370 430]);
add_block('simulink/Discontinuities/Relay',[mdl '/Capacitor Step 1 10 kVAr'], ...
    'OnSwitchValue','12','OffSwitchValue','8','OnOutputValue','10', ...
    'OffOutputValue','0','Position',[430 340 510 380]);
add_block('simulink/Discontinuities/Relay',[mdl '/Capacitor Step 2 10 kVAr'], ...
    'OnSwitchValue','22','OffSwitchValue','18','OnOutputValue','10', ...
    'OffOutputValue','0','Position',[430 410 510 450]);
add_block('simulink/Discontinuities/Relay',[mdl '/Capacitor Step 3 10 kVAr'], ...
    'OnSwitchValue','32','OffSwitchValue','28','OnOutputValue','10', ...
    'OffOutputValue','0','Position',[430 480 510 520]);
add_block('simulink/Math Operations/Sum',[mdl '/Total Capacitor Compensation'], ...
    'Inputs','+++','Position',[590 400 620 470]);
add_block('simulink/Math Operations/Sum',[mdl '/Grid Reactive Power'], ...
    'Inputs','+-','Position',[715 400 745 450]);

% Scopes and output logging.
add_block('simulink/Signal Routing/Mux',[mdl '/Active Power Mux'], ...
    'Inputs','3','Position',[1010 100 1015 220]);
add_block('simulink/Sinks/Scope',[mdl '/Active Power Scope'], ...
    'Position',[1080 125 1120 195]);
add_block('simulink/Signal Routing/Mux',[mdl '/Reactive Power Mux'], ...
    'Inputs','3','Position',[820 380 825 475]);
add_block('simulink/Sinks/Scope',[mdl '/Reactive Power Scope'], ...
    'Position',[900 405 940 465]);

% Load signal connections.
add_line(mdl,'Base Load 60 kW/1','Total Load/1');
add_line(mdl,'Load Step 1 +35 kW/1','Total Load/2');
add_line(mdl,'Load Step 2 +20 kW/1','Total Load/3');
add_line(mdl,'Load Step 3 -25 kW/1','Total Load/4');

% Active power EMS connections.
add_line(mdl,'Total Load/1','Load Minus Grid Limit/1');
add_line(mdl,'Grid Import Limit 80 kW/1','Load Minus Grid Limit/2');
add_line(mdl,'Load Minus Grid Limit/1','Positive Deficit/1');
add_line(mdl,'Positive Deficit/1','Battery Low Pass/1');
add_line(mdl,'Battery Low Pass/1','Battery Power Limit/1');
add_line(mdl,'Positive Deficit/1','Residual for Supercapacitor/1');
add_line(mdl,'Battery Power Limit/1','Residual for Supercapacitor/2');
add_line(mdl,'Residual for Supercapacitor/1','Supercapacitor Power Limit/1');
add_line(mdl,'Total Load/1','Grid Active Power/1');
add_line(mdl,'Battery Power Limit/1','Grid Active Power/2');
add_line(mdl,'Supercapacitor Power Limit/1','Grid Active Power/3');

add_line(mdl,'Total Load/1','Active Power Mux/1');
add_line(mdl,'Battery Power Limit/1','Active Power Mux/2');
add_line(mdl,'Grid Active Power/1','Active Power Mux/3');
add_line(mdl,'Active Power Mux/1','Active Power Scope/1');

% Reactive power/capacitor bank connections.
add_line(mdl,'Total Load/1','Load Q Approximation 0.5/1');
add_line(mdl,'Load Q Approximation 0.5/1','Capacitor Step 1 10 kVAr/1');
add_line(mdl,'Load Q Approximation 0.5/1','Capacitor Step 2 10 kVAr/1');
add_line(mdl,'Load Q Approximation 0.5/1','Capacitor Step 3 10 kVAr/1');
add_line(mdl,'Capacitor Step 1 10 kVAr/1','Total Capacitor Compensation/1');
add_line(mdl,'Capacitor Step 2 10 kVAr/1','Total Capacitor Compensation/2');
add_line(mdl,'Capacitor Step 3 10 kVAr/1','Total Capacitor Compensation/3');
add_line(mdl,'Load Q Approximation 0.5/1','Grid Reactive Power/1');
add_line(mdl,'Total Capacitor Compensation/1','Grid Reactive Power/2');
add_line(mdl,'Load Q Approximation 0.5/1','Reactive Power Mux/1');
add_line(mdl,'Total Capacitor Compensation/1','Reactive Power Mux/2');
add_line(mdl,'Grid Reactive Power/1','Reactive Power Mux/3');
add_line(mdl,'Reactive Power Mux/1','Reactive Power Scope/1');

% Arrange and save.
set_param(mdl,'ZoomFactor','FitSystem');
save_system(mdl,[mdl '.slx']);
open_system(mdl);
fprintf('Created %s.slx successfully. Press Run to simulate.\n',mdl);
fprintf(['Note: this first Simulink model is an averaged control-level model. ' ...
    'Battery SOC, supercapacitor SOC, detailed converters and electrical ' ...
    'network waveforms are next development stages.\n']);
