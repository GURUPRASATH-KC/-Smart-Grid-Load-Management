SMART GRID MATLAB R2024a STARTER PACKAGE

PROJECT
Intelligent Smart Grid Load Management Using Capacitor Bank,
Supercapacitor Bank and Battery Energy Storage System.

FILES
1. run_smart_grid_simulation.m
   Runs the initial averaged energy-management simulation.
   Produces:
   - smart_grid_performance.png
   - smart_grid_results.mat
   - smart_grid_results.csv

2. build_smart_grid_simulink.m
   Programmatically creates smart_grid_ems.slx using standard Simulink
   blocks. Run this script in MATLAB R2024a, then press Run in Simulink.

HOW TO START
1. Extract this ZIP file.
2. Open MATLAB R2024a.
3. Set MATLAB Current Folder to the extracted folder.
4. Run:
      run_smart_grid_simulation
5. Then run:
      build_smart_grid_simulink

IMPORTANT ENGINEERING SCOPE
This starter version is an averaged/control-level model using kW and kVAr.
It is intended to establish and test the energy-management logic first.
It is NOT yet a detailed three-phase switching model or a validated
electrical load-flow model. The voltage plot is a simplified trend estimate.
The next stage should add converter dynamics, battery/supercapacitor SOC
feedback, a more rigorous capacitor switching controller, and then a
three-phase network in Simscape Electrical if that toolbox is installed.

INITIAL ASSUMPTIONS
- Grid import target: 80 kW
- Load profile: 60 kW baseline with step changes
- Battery: 100 kWh, 40 kW maximum, 80% initial SOC
- Supercapacitor: 5 kWh equivalent, 25 kW maximum, 80% initial SOC
- Capacitor bank: 3 x 10 kVAr steps
- Battery response time constant: 3 seconds

These are illustrative simulation values, not final equipment ratings.
Replace them with the ratings and operating conditions selected for the
actual project.
