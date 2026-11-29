#!/usr/bin/env python3
"""
TESLA 55BUS906 / MT9602 MStar libutopia.so static FRC/MEMC analyzer.
Read-only. Never writes to a TV, NVRAM, registers, or firmware.
Usage: python3 analyze_utopia_memc.py /path/to/001_libutopia.so
"""
import argparse, hashlib, os, re, shutil, subprocess, sys
from pathlib import Path

TARGETS = [
 "MApi_XC_SendCmdToFRC", "MApi_XC_GetMsgFromFRC", "MApi_XC_PreInit_FRC",
 "MApi_XC_HSE_Control", "MDrv_XC_HSE_Control", "MDrv_XC_HSE_Init",
 "MDrv_XC_HSE_AdjustMEMCLevelWithHSE", "MDrv_SYS_GetMemcConfg",
 "_MDrv_SYS_GetMemcLevel", "HAL_SYS_GetMemcConfg", "HAL_SYS_GetMemcLevel",
 "MHal_FRC_IsSupportFRC_byEfuse", "MHal_SC_IsHSESupported",
 "MHal_SC_IsHSEEnabled",
 # Newly identified from the full 3.9 MB strings/symbol dump:
 "MDrv_FRC_IsByPass_MEMC", "MDrv_FRC_ByPass_Enable", "MDrv_FRC_Init",
 "MDrv_FRC_SetMemoryAddress", "MDrv_FRC_IPM_Init", "MDrv_FRC_OPM_Init",
 "MDrv_FRC_UpdateMDE", "MDrv_PQ_GetDelayTimeByMemc",
 "MDrv_PQ_SetFastPlaybyMemcDbg", "MDrv_PQ_ChangeMemConfigFor3D",
 "MDrv_XC_MemControl_Switch_Method_By_Vcnt", "MDrv_PNL_Is_SupportFRC",
 "MDrv_PNL_GetDefaultVfreq", "MDrv_XC_GetDelayTimeForFrc"
]
PAT = re.compile(r"(MEMC|MJC|FRC|HSE|MOTION|FRAME.?RATE|UTOPIA|XC_|PQ)", re.I)

def run(args):
    p = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                       text=True, errors="replace")
    return p.returncode, p.stdout

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("library", help="Path to libutopia.so")
    ap.add_argument("-o","--output",default="TESLA_LIBUTOPIA_MEMC_ANALYSIS.txt")
    ns=ap.parse_args()
    f=Path(ns.library)
    if not f.is_file():
        print("ERROR: library not found:",f); return 2
    data=f.read_bytes()
    out=[]
    def add(title, body):
        out.extend(["\n"+"="*78, title, "="*78, body.rstrip(), ""])
    add("FILE IDENTITY", "\n".join([
        "File: "+str(f.resolve()), "Size: "+str(len(data)),
        "SHA256: "+hashlib.sha256(data).hexdigest(),
        "ELF magic: "+("yes" if data[:4]==b"\x7fELF" else "NO"),
        "ELF class: "+({1:"ELF32",2:"ELF64"}.get(data[4],"unknown") if len(data)>5 else "unknown"),
        "Endian: "+({1:"little",2:"big"}.get(data[5],"unknown") if len(data)>5 else "unknown")
    ]))
    tools=["file","readelf","nm","objdump","strings"]
    add("AVAILABLE TOOLS","\n".join(t+": "+(shutil.which(t) or "not found") for t in tools))
    if shutil.which("file"):
        add("FILE TYPE",run(["file",str(f)])[1])
    if shutil.which("readelf"):
        for title,cmd in [
            ("ELF HEADER",["readelf","-h",str(f)]),
            ("PROGRAM HEADERS",["readelf","-l",str(f)]),
            ("DYNAMIC SECTION",["readelf","-d",str(f)]),
            ("DYNAMIC SYMBOLS",["readelf","--dyn-syms","-W",str(f)]),
            ("FULL SYMBOL TABLE",["readelf","-sW",str(f)])
        ]:
            rc,s=run(cmd); add(title,s if rc==0 else "Command failed:\n"+s)
    symtext=""
    if shutil.which("nm"):
        rc,s=run(["nm","-D","-C","--defined-only",str(f)])
        symtext=s
        add("DEFINED DYNAMIC SYMBOLS",s if rc==0 else "nm failed:\n"+s)
    if shutil.which("strings"):
        rc,s=run(["strings","-a","-n","5",str(f)])
        hits=[x for x in s.splitlines() if PAT.search(x)]
        add("RELEVANT STRINGS (filtered)", "\n".join(hits[:3000]) or "No matching strings.")
    else:
        add("RELEVANT STRINGS","Install GNU binutils (strings) to extract strings.")
    if shutil.which("objdump"):
        # Disassemble the whole library once; extract function blocks by symbol label.
        rc,dis=run(["objdump","-d","-C","-M","reg-names-std",str(f)])
        if rc==0:
            lines=dis.splitlines()
            selected=[]
            for i,line in enumerate(lines):
                if re.search(r"<[^>]*(?:"+"|".join(re.escape(x) for x in TARGETS)+r")[^>]*>:",line,re.I):
                    selected.extend(lines[max(0,i-2):min(len(lines),i+220)])
                    selected.append("")
            add("TARGETED FRC/MEMC DISASSEMBLY",
                "\n".join(selected[:18000]) if selected else
                "No matching exported/local symbol labels found by objdump. Check the full symbol table and strings.")
        else: add("DISASSEMBLY","objdump failed:\n"+dis)
    else:
        add("DISASSEMBLY","Install GNU binutils (objdump).")
    add("AUTOMATIC INTERPRETATION", "\n".join([
        "This is static analysis only; strings and function names do not prove hardware capability.",
        "FRC may mean frame-rate conversion, command transport, or timing control; it is not automatically MEMC.",
        "HSE is not synonymous with motion-compensated frame interpolation.",
        "A function returning a constant or an EFUSE gate must be interpreted with its call sites.",
        "Before any activation attempt, identify: (1) exact FRC command ABI, (2) resource/device handle setup,",
        "(3) supported-mode/EFUSE result for this board, (4) buffer allocation and firmware handshake,",
        "(5) actual motion-estimation/compensation path and panel timing support.",
        "Do not replay guessed Utopia command IDs or write arbitrary settings/registers."
    ]))
    Path(ns.output).write_text("\n".join(out),encoding="utf-8")
    print("Report written:",Path(ns.output).resolve())
    print("Library SHA256:",hashlib.sha256(data).hexdigest())
    print("Bytes:",len(data))
    return 0

if __name__=="__main__":
    sys.exit(main())
