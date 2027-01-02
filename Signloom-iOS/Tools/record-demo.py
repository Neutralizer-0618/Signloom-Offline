"""Record just the test's isolated simulator screen between two test attachments."""
import argparse
import os
from pathlib import Path
import re
import signal
import subprocess
import sys

def main():
    args=argparse.ArgumentParser()
    args.add_argument("simulator")
    args.add_argument("label")
    args.add_argument("derived")
    opts=args.parse_args()
    if not re.fullmatch("[0-9A-Fa-f-]{36}",opts.simulator) or not re.fullmatch("[A-Za-z0-9-]+",opts.label):
        raise ValueError("Use a booted Simulator UUID and a fresh alphanumeric recording label")
    os.chdir(Path(__file__).resolve().parents[1])
    out=Path(".qa")
    (out/"logs").mkdir(parents=True,exist_ok=True)
    label=opts.label
    movie=out/(label+".mp4")
    report=out/(label+".xcresult")
    assert not report.exists() and not movie.exists()
    test=["xcodebuild","-project","Signloom.xcodeproj","-scheme","Signloom","-derivedDataPath",opts.derived,
          "-parallel-testing-enabled","NO","-jobs","4","-destination","platform=iOS Simulator,id="+opts.simulator,
          "test","-resultBundlePath",str(report),"-only-testing:SignloomUITests/FlowTests/testGuidedLesson"]
    recorder=None
    success=False
    def finish():
        if recorder is not None and recorder.poll() is None:
            recorder.send_signal(signal.SIGINT)
            recorder.wait(timeout=35)
    with open(out/"logs"/(label+".log"),"w") as log:
        proc=subprocess.Popen(test,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,bufsize=1)
        try:
            for line in proc.stdout:
                log.write(line)
                log.flush()
                if "Added attachment named 'guideStart'" in line and recorder is None:
                    recorder=subprocess.Popen(["xcrun","simctl","io",opts.simulator,"recordVideo","--codec=h264",str(movie)])
                    print("Demo recording started",flush=True)
                elif "Added attachment named 'guideEnd'" in line and recorder is not None:
                    finish()
                    success=True
                if "error: -" in line or "Test Case " in line:
                    print(line.strip()[:250],flush=True)
        finally:
            finish()
            proc.wait()
        if proc.returncode or not success or not movie.exists():
            raise RuntimeError("Check the test log before using this recording")
        print(movie,movie.stat().st_size)

if __name__=="__main__":
    main()
