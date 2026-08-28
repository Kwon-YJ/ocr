"""FastAPI REST server for PP-OCRv6 ONNX OCR."""

from contextlib import asynccontextmanager
from typing import Any

import uvicorn
from fastapi import FastAPI, File, UploadFile, HTTPException
from fastapi.responses import JSONResponse

from .config import DEFAULT_HOST, DEFAULT_PORT
from .engine import get_ocr_engine


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Load the OCR model once when the server starts."""
    get_ocr_engine()
    yield


app = FastAPI(
    title="PP-OCRv6 ONNX OCR Server",
    description="REST API for text detection and recognition using PP-OCRv6 ONNX models.",
    version="0.1.0",
    lifespan=lifespan,
)


@app.get("/health")
async def health() -> dict:
    """Health check endpoint."""
    return {"status": "ok"}


@app.post("/ocr")
async def ocr(file: UploadFile = File(...)) -> JSONResponse:
    """Receive an image and return OCR results.

    Response format:
    {
        "results": [
            {
                "box": [[x1,y1], [x2,y2], [x3,y3], [x4,y4]],
                "text": "recognized text",
                "score": 0.95
            },
            ...
        ]
    }
    """
    if file.content_type and not file.content_type.startswith("image/"):
        raise HTTPException(status_code=400, detail="Uploaded file must be an image")

    try:
        contents = await file.read()
        if not contents:
            raise HTTPException(status_code=400, detail="Empty file")

        engine = get_ocr_engine()
        img = engine.bytes_to_image(contents)
        raw_results = engine.recognize(img)

        results: list[dict[str, Any]] = []
        for box, (text, score) in raw_results[0]:
            results.append(
                {
                    "box": box,
                    "text": text,
                    "score": float(score),
                }
            )

        return JSONResponse(content={"results": results})
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"OCR failed: {exc}") from exc


def main() -> None:
    """CLI entry point to start the uvicorn server."""
    uvicorn.run("ocr_server.main:app", host=DEFAULT_HOST, port=DEFAULT_PORT)
