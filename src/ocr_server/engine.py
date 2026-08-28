"""ONNX OCR engine using PP-OCRv6 models."""

import cv2
import numpy as np
from onnxocr.onnx_paddleocr import ONNXPaddleOcr

from .config import (
    DET_MODEL_PATH,
    REC_MODEL_PATH,
    REC_CHAR_DICT_PATH,
    REC_IMAGE_SHAPE,
    DROP_SCORE,
)


class OcrEngine:
    """Wrapper around ONNXRuntime PP-OCRv6 pipeline."""

    def __init__(self) -> None:
        if not DET_MODEL_PATH.exists():
            raise FileNotFoundError(f"Detection model not found: {DET_MODEL_PATH}")
        if not REC_MODEL_PATH.exists():
            raise FileNotFoundError(f"Recognition model not found: {REC_MODEL_PATH}")
        if not REC_CHAR_DICT_PATH.exists():
            raise FileNotFoundError(f"Character dict not found: {REC_CHAR_DICT_PATH}")

        self.model = ONNXPaddleOcr(
            use_gpu=False,
            use_angle_cls=False,
            det_model_dir=str(DET_MODEL_PATH),
            rec_model_dir=str(REC_MODEL_PATH),
            rec_char_dict_path=str(REC_CHAR_DICT_PATH),
            rec_image_shape=REC_IMAGE_SHAPE,
            drop_score=DROP_SCORE,
        )

    def recognize(self, image: np.ndarray) -> list:
        """Run OCR on a BGR image.

        Returns a list of detections: [[box], (text, score)].
        """
        return self.model.ocr(image)

    @staticmethod
    def bytes_to_image(data: bytes) -> np.ndarray:
        """Convert raw image bytes to an OpenCV BGR image."""
        arr = np.frombuffer(data, dtype=np.uint8)
        img = cv2.imdecode(arr, cv2.IMREAD_COLOR)
        if img is None:
            raise ValueError("Unable to decode image bytes")
        return img


_ocr_engine: OcrEngine | None = None


def get_ocr_engine() -> OcrEngine:
    """Return a singleton OCR engine instance."""
    global _ocr_engine
    if _ocr_engine is None:
        _ocr_engine = OcrEngine()
    return _ocr_engine
