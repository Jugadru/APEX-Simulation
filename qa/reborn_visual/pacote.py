"""Verifica e empacota os doze GLBs instaláveis da frota REBORN."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import struct
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


ROOT = Path(__file__).resolve().parents[2]
MANIFEST = Path("qa/reborn_visual/candidatos.json")
ASSETS = Path("assets/next_gen_preview")
DIRECTORIES = {"c02": "reborn-2012", "e04": "reborn-endurance", "rc3": "reborn-gt"}
PRIOR_LOD3 = {"e04": 20_998, "rc3": 18_228}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def contents():
    manifest = (ROOT / MANIFEST).read_bytes()
    yield MANIFEST, manifest
    instructions = MANIFEST.with_name("README.md")
    yield instructions, (ROOT / instructions).read_bytes()
    template = (ROOT / "qa/endurance_e04/import-profile.txt").read_text()
    import_profile = "\n".join(
        line for line in template.splitlines() if not line.startswith("import_script/path=")
    ).replace("gltf/embedded_image_handling=3", "gltf/embedded_image_handling=1") + "\n"

    for candidate in json.loads(manifest)["modelos"]:
        profile = candidate["perfil_atual"]
        directory = ASSETS / DIRECTORIES[profile]
        receipt_path = directory / "geracao-lods.json"
        receipt_text = (ROOT / receipt_path).read_bytes()
        receipt = json.loads(receipt_text)
        levels = receipt["niveis"]
        if receipt["sha256_fonte"] != candidate["sha256"] or [row["lod"] for row in levels] != list(range(4)):
            raise ValueError(f"Revisão ou conjunto de LODs inválido: {receipt_path}")
        counts = [row["triangulos"] for row in levels]
        if any(left <= right for left, right in zip(counts, counts[1:])) or counts[-1] <= 0:
            raise ValueError(f"Os LODs devem ficar progressivamente mais leves: {receipt_path}")
        if profile in PRIOR_LOD3 and counts[-1] >= PRIOR_LOD3[profile]:
            raise ValueError(f"LOD3 anterior à otimização: {receipt_path}")
        for index, level in enumerate(levels):
            scene = directory / f"apex-reborn-lod{index}.glb"
            data = (ROOT / scene).read_bytes()
            if scene.name != level["arquivo"] or digest(data) != level["sha256"]:
                raise ValueError(f"GLB diferente do relatório de preparação: {scene}")
            if profile == "c02":
                length, = struct.unpack_from("<I", data, 12)
                document = json.loads(data[20:20 + length])
                actuator = next((node for node in document["nodes"] if node.get("name") == "DRS_Actuator"), {})
                if "skin" not in actuator:
                    raise ValueError(f"GLB sem a articulação do acionador do DRS: {scene}")
            yield scene, data
            yield scene.with_suffix(".glb.import"), import_profile.encode()
        yield receipt_path, receipt_text


def build(destination):
    if destination.exists():
        raise FileExistsError(destination)
    with TemporaryDirectory(dir=destination.parent) as scratch:
        pending = Path(scratch) / destination.name
        checksums = {}
        with ZipFile(pending, "w", compression=ZIP_DEFLATED, compresslevel=2) as bundle:
            for path, data in contents():
                name = path.as_posix()
                checksums[name] = digest(data)
                bundle.writestr(ZipInfo(name), data, compress_type=ZIP_DEFLATED, compresslevel=2)
            checksums_text = "".join(f"{checksums[name]}  {name}\n" for name in sorted(checksums))
            bundle.writestr(ZipInfo("SHA256SUMS"), checksums_text, compress_type=ZIP_DEFLATED)
        with ZipFile(pending) as bundle:
            for name, expected in checksums.items():
                if digest(bundle.read(name)) != expected:
                    raise ValueError(f"SHA-256 incorreto dentro do ZIP: {name}")
        os.link(pending, destination)
    print(destination)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zip", type=Path)
    build(parser.parse_args().zip.resolve())
