"""MIMIC-IV itemids used in this project.
Verified against d_items / d_labitems in notebooks/00_checks.ipynb (24 Nov 2026).
"""

# ---------- Vitals (chartevents) ----------
HEART_RATE      = 220045
SBP_ART         = 220050   # systolic BP, arterial line (33% of stays)
SBP_NIBP        = 220179   # systolic BP, cuff (99%)
MBP_ART         = 220052   # mean BP, arterial line
MBP_NIBP        = 220181   # mean BP, cuff
RESP_RATE       = 220210   # main
RESP_RATE_TOTAL = 224690   # fallback (ventilated patients)
SPO2            = 220277
TEMP_C          = 223762
TEMP_F          = 223761   # convert to °C, then merge
GCS_EYE, GCS_VERBAL, GCS_MOTOR = 220739, 223900, 223901

# ---------- Bedside exam (chartevents_exam) ----------
EXAM = {
    "skin_temp":      [224027],
    "skin_color":     [224028],
    "skin_condition": [224860],
    "cap_refill":     [223951, 224308],          # R, L
    "pulse_radial":   [223936, 223948],          # R, L
    "pulse_dp":       [223934, 223943],          # foot (dorsalis pedis) R, L
    "pulse_pt":       [223935, 223947],          # ankle (posterior tibial) R, L
    "lung":           [223986, 223987, 223988, 223989],
    "edema":          [224031],
    "orientation":    [223898],
    "braden":         [224054, 224055, 224056, 224057, 224058, 224059],
}

# ---------- Labs (labevents) ----------
LACTATE, CREATININE, UREA = 50813, 50912, 51006
SODIUM, CHLORIDE          = 50983, 50902
PH, BICARBONATE           = 50820, 50882
TROPONIN_T                = 51003

# ---------- Mechanical circulatory support (label only, never a feature) ----------
MCS_PROC  = [224272, 228169, 229529, 229530]   # procedureevents: IABP, Impella, ECMO lines
MCS_CHART = [220120, 227980, 224322,           # chartevents: IABP running
             228154, 229671,                   # Impella flow
             229270, 229277, 224660]           # ECMO flow / speed