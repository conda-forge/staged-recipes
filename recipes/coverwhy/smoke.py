"""Synthetic smoke test of installed CLI entry points."""
from pathlib import Path
from tempfile import TemporaryDirectory
from subprocess import run
import shutil

with TemporaryDirectory() as temp:
    p=Path(temp)
    a="TN:\nSF:src/a.py\nDA:1,1\nDA:2,1\nLF:2\nLH:2\nend_of_record\n"
    b="TN:\nSF:src/b.py\nDA:1,0\nDA:2,0\nLF:2\nLH:0\nend_of_record\n"
    (p/"base.info").write_text(a+b, encoding="utf-8")
    (p/"head.info").write_text(a, encoding="utf-8")
    (p/"base.xml").write_text('<testsuite name="suite" tests="2" failures="0"><testcase classname="Example" name="a"/><testcase classname="Example" name="b"/></testsuite>', encoding="utf-8")
    (p/"head.xml").write_text('<testsuite name="suite" tests="1" failures="0"><testcase classname="Example" name="a"/></testsuite>', encoding="utf-8")
    r=run([shutil.which("coverwhy"),str(p/"base.info"),str(p/"head.info"),"--format","lcov","--explain"],capture_output=True,text=True,check=True)
    print(r.stdout)
    assert "src/b.py" in r.stdout and "50.00%" in r.stdout and "100.00%" in r.stdout, r.stdout
    r=run([shutil.which("coverwhy-tests"),"compare",str(p/"base.xml"),str(p/"head.xml"),"--all"],capture_output=True,text=True,check=True)
    print(r.stdout)
    diagnosis=r.stdout.split("Limits:",1)[0]
    assert "missing" in diagnosis.lower() and "Example" in diagnosis and "b" in diagnosis, r.stdout
    assert "incomplete, so not matched" not in diagnosis, r.stdout
