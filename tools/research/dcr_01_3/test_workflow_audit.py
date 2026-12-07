import unittest
from workflow_audit import audit

PREFIX = 'name: fixture\non: pull_request\npermissions:\n  contents: read\njobs:\n  test:\n    runs-on: ubuntu-latest\n    steps:\n'
PIN = 'a'*40
CASES = {
    'yaml': ('      - run: python -m pip install --only-binary=:all: --disable-pip-version-check\n', 'YAML'),
    'mutable': ('      - uses: actions/checkout@v4\n', 'MUTABLE_REF'),
    'injection': ('      - run: echo "${{ github.event.pull_request.title }}"\n', 'TEMPLATE_REVIEW'),
    'duplicate': ('      - run: echo one\n        run: echo two\n', 'DUPLICATE_KEY'),
    'python': ("      - run: |\n          python3 - <<'PY'\n          def invalid(:\n          PY\n", 'PYTHON'),
    'unclosed': ("      - run: |\n          python3 - <<'PY'\n          print(42)\n", 'HEREDOC_UNCLOSED'),
    'control_binary': ('      - run: |\n          python -m pip install --only-binary=:all: --disable-pip-version-check\n', None),
    'control_pin': ('      - uses: actions/checkout@'+PIN+'\n', None),
    'control_env': ('      - env:\n          TITLE: ${{ github.event.pull_request.title }}\n        run: echo "$TITLE"\n', None),
    'control_python': ("      - run: |\n          python3 - <<'PY'\n          print(42)\n          PY\n", None),
    'control_local': ('      - uses: ./local-action\n', None),
}

class WorkflowAuditTests(unittest.TestCase):
    def test_frozen_cases(self):
        for name,(body,expected) in CASES.items():
            with self.subTest(name=name):
                r=audit((PREFIX+body).encode())
                self.assertEqual({x['code'] for x in r['findings']}, {expected} if expected else set())
    def test_compile_semantic_error(self):
        r=audit((PREFIX+"      - run: |\n          python - <<'PY'\n          return 42\n          PY\n").encode())
        self.assertEqual(r['findings'][0]['code'],'PYTHON')
    def test_dynamic_python_skipped(self):
        r=audit((PREFIX+"      - run: |\n          python - <<'PY'\n          print('${{ inputs.value }}')\n          PY\n").encode())
        self.assertEqual((r['python_blocks'],r['python_skipped']),(0,1))
    def test_unquoted_python_skipped(self):
        r=audit((PREFIX+'      - run: |\n          python3 - <<PY\n          print(42)\n          PY\n').encode())
        self.assertEqual((r['python_blocks'],r['python_skipped']),(0,1))
    def test_reusable_workflow_ref(self):
        r=audit(b'on: push\njobs:\n  reuse:\n    uses: owner/repo/.github/workflows/test.yml@main\n')
        self.assertEqual(r['findings'][0]['code'],'MUTABLE_REF')
    def test_alias_cycle_terminates(self):
        self.assertEqual(audit(b'on: push\njobs: &a {x: *a}\n')['findings'][0]['code'],'YAML_ALIAS_CYCLE')
    def test_env_keys_are_not_step_commands(self):
        r=audit((PREFIX+'      - env:\n          uses: arbitrary\n          run: not a shell\n        run: echo ok\n').encode())
        self.assertEqual(r['findings'],[])
    def test_alias_reused_in_step_is_checked(self):
        r=audit(b'on: push\nx: &step {uses: actions/checkout@v4}\njobs:\n  test:\n    steps: [*step]\n')
        self.assertEqual(r['findings'][0]['code'],'MUTABLE_REF')
    def test_yaml_root(self):
        self.assertEqual(audit(b'[]')['findings'][0]['code'],'YAML_ROOT')
    def test_literal_on_not_boolean(self):
        self.assertFalse(audit((PREFIX+CASES['control_pin'][0]).encode())['findings'])

if __name__=='__main__': unittest.main()
