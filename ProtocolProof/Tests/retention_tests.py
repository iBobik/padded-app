"""Retention regression selfchecks against a real completed invocation, not execution proof.

Usage: python3 -B ProtocolProof/Tests/retention_tests.py INVOCATION
Only disposable copies in the fixed approved scratch are modified.
"""
import json
import contextlib
import io
import os
from pathlib import Path
import shutil
import sys
import tempfile
import unittest
from unittest.mock import patch

import evidence


class RetentionTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix="padded-retention-test-",
                                                     dir=evidence.retention_scratch())
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name) / SOURCE.name
        self.root.mkdir()
        self.inventory = evidence.proof_inventory(SOURCE)
        for item in self.inventory:
            target = self.root / item["path"]
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(SOURCE / item["path"], target)

    def test_identical_copy_preserves_all_relative_hashes(self):
        self.assertEqual(evidence.proof_inventory(self.root), self.inventory)

    def test_retained_proof_survives_source_retirement(self):
        output = io.StringIO()
        with patch.object(evidence, "retention_scratch", return_value=Path(self.temporary.name)), \
                contextlib.redirect_stdout(output):
            evidence.retain_proof(self.root)
        bundle = next(Path(self.temporary.name).glob("padded-protocol-proof-*"))
        manifest = evidence.load_json(bundle / "retention.json")
        shutil.rmtree(self.root)  # This test's disposable copy only, never SOURCE.
        retained = bundle / SOURCE.name
        self.assertEqual(manifest["files"], evidence.proof_inventory(retained))
        self.assertIn(str(retained / "receipt.json"), output.getvalue())
        self.assertEqual(manifest["sourceInvocation"], str(self.root))
        self.assertFalse((retained / "home").exists())
        self.assertTrue(all(not (retained / x["path"]).stat().st_mode & 0o222 for x in self.inventory))

    def test_missing_repeat_receipt_rejected(self):
        next(self.root.glob("repeat-*/receipt.json")).unlink()
        with self.assertRaises(ValueError):
            evidence.proof_inventory(self.root)

    def test_missing_negative_observation_rejected(self):
        next(self.root.glob("expected-failure-*/observations/deliberate-failure-control.json")).unlink()
        with self.assertRaises(ValueError):
            evidence.proof_inventory(self.root)

    def test_tampered_executable_rejected(self):
        receipt = evidence.load_json(self.root / "receipt.json")
        executable = next(x["path"] for x in receipt["artifacts"] if x["path"].endswith("/protocol-proof"))
        (self.root / executable).write_bytes(b"not the executed code")
        with self.assertRaises(ValueError):
            evidence.proof_inventory(self.root)

    def test_symlink_copy_source_rejected(self):
        source = self.root / "validator-checks.json"
        source.unlink()
        source.symlink_to(SOURCE / source.name)
        with self.assertRaises(ValueError):
            evidence.proof_inventory(self.root)

    def test_incomplete_validator_checks_rejected_even_with_updated_hash(self):
        path = self.root / "validator-checks.json"
        path.write_text("[]\n")
        receipt = evidence.load_json(self.root / "receipt.json")
        for item in receipt["artifacts"]:
            if item["path"] == path.name:
                item["sha256"] = evidence.digest(path)
        (self.root / "receipt.json").write_text(json.dumps(receipt))
        with self.assertRaises(ValueError):
            evidence.proof_inventory(self.root)

    def test_output_and_environment_cannot_redirect_scratch(self):
        scratch = evidence.retention_scratch()
        with patch.dict(os.environ, {"TMPDIR": str(self.root), "HOME": str(self.root)}):
            self.assertEqual(evidence.retention_scratch(), scratch)
        with patch.object(evidence.subprocess, "check_output", return_value=str(self.root) + "/"):
            with self.assertRaises(ValueError):
                evidence.retention_scratch()

    def test_copy_corruption_fails_before_complete_manifest(self):
        original = evidence.shutil.copyfileobj
        def corrupt(incoming, outgoing):
            original(incoming, outgoing)
            outgoing.write(b"corruption")
        # Keep the intentionally failed copy inside this test's disposable root.
        with patch.object(evidence, "retention_scratch", return_value=Path(self.temporary.name)), \
                patch.object(evidence.shutil, "copyfileobj", side_effect=corrupt):
            with self.assertRaises(ValueError):
                evidence.retain_proof(self.root)
        self.assertEqual(list(Path(self.temporary.name).glob("padded-protocol-proof-*/retention.json")), [])
        self.assertEqual(evidence.proof_inventory(SOURCE), self.inventory)


if __name__ == "__main__":
    SOURCE = Path(sys.argv.pop(1)).absolute()
    unittest.main()
