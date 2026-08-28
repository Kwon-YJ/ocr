"""Download PP-OCRv6 small ONNX models and character dict from HuggingFace."""

import yaml
from pathlib import Path

from huggingface_hub import snapshot_download

PROJECT_ROOT = Path(__file__).resolve().parent.parent
MODELS_DIR = PROJECT_ROOT / "models"
MODELS_DIR.mkdir(exist_ok=True)

REPOS = {
    "PP-OCRv6_small_det_onnx": "PaddlePaddle/PP-OCRv6_small_det_onnx",
    "PP-OCRv6_small_rec_onnx": "PaddlePaddle/PP-OCRv6_small_rec_onnx",
}


def download_models() -> None:
    for local_name, repo_id in REPOS.items():
        local_dir = MODELS_DIR / local_name
        if local_dir.exists() and any(local_dir.iterdir()):
            print(f"Skipping {local_name} (already exists)")
            continue
        print(f"Downloading {repo_id}...")
        snapshot_download(repo_id=repo_id, local_dir=str(local_dir))
        print(f"Saved to {local_dir}")


def extract_character_dict() -> None:
    rec_yml = MODELS_DIR / "PP-OCRv6_small_rec_onnx" / "inference.yml"
    dict_path = MODELS_DIR / "ppocrv6_dict.txt"

    if not rec_yml.exists():
        raise FileNotFoundError(f"Recognition config not found: {rec_yml}")

    with rec_yml.open("r", encoding="utf-8") as f:
        config = yaml.safe_load(f)

    characters = config["PostProcess"]["character_dict"]
    with dict_path.open("w", encoding="utf-8") as f:
        for char in characters:
            f.write(f"{char}\n")

    print(f"Extracted {len(characters)} characters to {dict_path}")


if __name__ == "__main__":
    download_models()
    extract_character_dict()
    print("Done.")
