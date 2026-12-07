import unittest
from workflow_audit import audit
from test_workflow_audit import PREFIX

class PrefixedHeredocTests(unittest.TestCase):
    def test_literal_environment_assignment(self):
        r=audit((PREFIX+"      - run: |\n          PYTHONPATH=tools python3 - <<'PY'\n          print(42)\n          PY\n").encode())
        self.assertEqual((r["python_blocks"],r["python_skipped"],r["findings"]),(1,0,[]))
    def test_multiple_literal_environment_assignments(self):
        r=audit((PREFIX+"      - run: |\n          PYTHONPATH=tools PYTHONUTF8=1 python3 - <<'PY'\n          return 42\n          PY\n").encode())
        self.assertEqual(r["python_blocks"],1)
        self.assertEqual(r["findings"][0]["code"],"PYTHON")
    def test_dynamic_environment_prefix_stays_conservative(self):
        r=audit((PREFIX+"      - run: |\n          PYTHONPATH=$SOMETHING python3 - <<'PY'\n          print(42)\n          PY\n").encode())
        self.assertEqual((r["python_blocks"],r["python_skipped"]),(0,1))

    def test_tee_pipeline_literal(self):
        r=audit((PREFIX+"      - run: |\n          python3 - <<'PY' | tee metric-geometry.log\n          print(42)\n          PY\n").encode())
        self.assertEqual((r["python_blocks"],r["python_skipped"],r["findings"]),(1,0,[]))
    def test_command_substitution_literal(self):
        r=audit((PREFIX+"      - run: |\n          if true; then\n            verdict=$(python3 - <<'PY'\n          print('READY')\n          PY\n            )\n          fi\n").encode())
        self.assertEqual((r["python_blocks"],r["python_skipped"],r["findings"]),(1,0,[]))
    def test_tee_pipeline_invalid_python(self):
        r=audit((PREFIX+"      - run: |\n          python3 - <<'PY' | tee report.log\n          return 42\n          PY\n").encode())
        self.assertEqual(r["python_blocks"],1)
        self.assertEqual(r["findings"][0]["code"],"PYTHON")
