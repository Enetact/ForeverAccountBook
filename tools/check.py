"""Run all synthetic tests using the Lua 5.1 runtime in lupa."""
from pathlib import Path
import runpy
root = Path(__file__).resolve().parent.parent
for test in sorted((root/'tests').glob('test_*.py')):
    runpy.run_path(str(test),run_name='__main__')
print("All add-on checks passed.")

