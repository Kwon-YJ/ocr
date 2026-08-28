"""OCR server configuration."""

import os
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent.parent.parent
MODELS_DIR = PROJECT_ROOT / "models"

DET_MODEL_PATH = MODELS_DIR / "PP-OCRv6_small_det_onnx" / "inference.onnx"
REC_MODEL_PATH = MODELS_DIR / "PP-OCRv6_small_rec_onnx" / "inference.onnx"
REC_CHAR_DICT_PATH = MODELS_DIR / "ppocrv6_dict.txt"

REC_IMAGE_SHAPE = "3,48,320"
DROP_SCORE = 0.5

DEFAULT_HOST = "0.0.0.0"
DEFAULT_PORT = int(os.environ.get("OCR_SERVER_PORT", "8015"))
