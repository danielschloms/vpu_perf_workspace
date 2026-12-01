"""stages.py <target> <first_pc_hex> <count> [skip_nops]: per-instruction ETISS stage times from the match file."""
import sys
t, pc0, cnt = sys.argv[1], int(sys.argv[2], 16), int(sys.argv[3])
KEEP = ("EX_stg", "V_ID_stg", "V_IQ_stg", "V_DISP_stg", "V1_Unpack_stg", "V1_Pack_stg", "V2_Unpack_stg", "V2_Pack_stg")
lines = open(f"/mnt/traces_ram/match/{t}_128x32_match.txt").read().splitlines()
start = None
for i, l in enumerate(lines):
    f = [x.strip() for x in l.split("|")]
    if int(f[0], 16) == pc0:
        start = i; break
rt = None
for l in lines[start:start + cnt]:
    f = [x.strip() for x in l.split("|")]
    if f[1] == "addi" and "nop" in sys.argv[4:]: continue
    st = {x.split(":")[0]: int(x.split(":")[1]) for x in f[7:] if ":" in x}
    print(f"{f[0]} {f[1]:12} {f[4]:9} {f[5]:9} " + " ".join(f"{k.replace('_stg','')}={st[k]}" for k in KEEP if k in st))
