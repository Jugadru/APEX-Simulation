"""Focused literal shell forms observed in the frozen APEX corpus."""
import unittest
from workflow_audit import audit
from test_workflow_audit import PREFIX


def fixture(opener, body='print(42)', after=''):
    lines = [opener, body, 'PY', *after.splitlines()]
    return (PREFIX + '      - run: |\n' + ''.join('          '+line+'\n' for line in lines)).encode()


class HeredocFormTests(unittest.TestCase):
    def test_environment_assignment(self):
        for line in ("PYTHONPATH=tools python3 - <<'PY'", "A=one B=/tmp python3 - <<'PY'"):
            with self.subTest(line=line):
                r = audit(fixture(line))
                self.assertEqual((r['python_blocks'], r['python_skipped'], r['findings']), (1,0,[]))

    def test_tee_pipeline(self):
        r = audit(fixture("python3 - <<'PY' | tee metric-geometry.log"))
        self.assertEqual((r['python_blocks'], r['python_skipped'], r['findings']), (1,0,[]))

    def test_command_substitution(self):
        r = audit(fixture("verdict=$(python3 - <<'PY'", after=')'))
        self.assertEqual((r['python_blocks'], r['python_skipped'], r['findings']), (1,0,[]))

    def test_invalid_body_in_each_form(self):
        for line in ("PYTHONPATH=tools python3 - <<'PY'", "python3 - <<'PY' | tee metric.log", "verdict=$(python3 - <<'PY'"):
            with self.subTest(line=line):
                r = audit(fixture(line, 'return 42', ')'))
                self.assertEqual([x['code'] for x in r['findings']], ['PYTHON'])

    def test_unknown_shell_form_stays_skipped(self):
        r = audit(fixture("PYTHONPATH=\"$DYNAMIC\" python3 - <<'PY'"))
        self.assertEqual((r['python_blocks'], r['python_skipped']), (0,1))

    def test_dynamic_source_stays_skipped(self):
        r = audit(fixture("PYTHONPATH=tools python3 - <<'PY'", 'print("${{ inputs.value }}")'))
        self.assertEqual((r['python_blocks'], r['python_skipped']), (0,1))

    def test_tab_strip(self):
        r = audit((PREFIX+"      - run: |\n          PYTHONPATH=tools python3 - <<-'PY'\n          \tprint(42)\n          \tPY\n").encode())
        self.assertEqual((r['python_blocks'],r['python_skipped'],r['findings']),(1,0,[]))

if __name__ == '__main__': unittest.main()
