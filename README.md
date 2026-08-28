# PP-OCRv6 ONNX OCR Server

M1 Mac(Apple Silicon) 환경에서 HuggingFace `PaddlePaddle/pp-ocrv6` 컬렉션의 ONNX 모델을 이용해 이미지 OCR을 수행하는 REST API 서버입니다. Python 패키지 관리는 `uv`를 사용합니다.

## 환경

- M1 Mac Mini (arm64), macOS 26.3, RAM 8GB
- Python 3.11
- `uv` 0.10.8

## 사용 모델

| 역할 | 모델 | 크기 |
|------|------|------|
| Text Detection | `PaddlePaddle/PP-OCRv6_small_det_onnx` | 2.48M |
| Text Recognition | `PaddlePaddle/PP-OCRv6_small_rec_onnx` | 5.29M |

PP-OCRv6 small recognition 모델은 중국어(간체/번체), 영어, 일본어 및 라틴 문자 46개 언어를 단일 모델로 지원합니다.

## 설치

```bash
uv sync
```

## 모델 다운로드

최초 설정 시 다음 명령으로 모델과 문자 사전을 다운로드합니다.

```bash
uv run python scripts/download_models.py
```

또는 HuggingFace에서 직접 다운로드할 수 있습니다:

```bash
huggingface-cli download PaddlePaddle/PP-OCRv6_small_det_onnx --local-dir models/PP-OCRv6_small_det_onnx
huggingface-cli download PaddlePaddle/PP-OCRv6_small_rec_onnx --local-dir models/PP-OCRv6_small_rec_onnx
```

## 서버 실행

```bash
uv run ocr-server
```

기본적으로 `http://0.0.0.0:8015`에서 실행됩니다. 포트는 환경 변수 `OCR_SERVER_PORT`로 변경할 수 있습니다.

## API 사용

### Health check

```bash
curl http://127.0.0.1:8015/health
```

### OCR

```bash
curl -X POST http://127.0.0.1:8015/ocr \
  -F "file=@test_images/sample.png"
```

응답 예시:

```json
{
  "results": [
    {
      "box": [[18.0, 24.0], [250.0, 24.0], [250.0, 57.0], [18.0, 57.0]],
      "text": "Hello World 123",
      "score": 0.997
    }
  ]
}
```

## 프로젝트 구조

```
.
├── models/                          # 다운로드된 ONNX 모델
│   ├── PP-OCRv6_small_det_onnx/
│   ├── PP-OCRv6_small_rec_onnx/
│   └── ppocrv6_dict.txt
├── scripts/
│   ├── download_models.py           # 모델 다운로드 스크립트
│   ├── setup_external_access.sh     # 외부 접근(UPnP 포트포워딩) 설정
│   └── remove_external_access.sh    # 외부 접근 설정 제거
├── src/ocr_server/
│   ├── main.py                      # FastAPI 앱
│   ├── engine.py                    # ONNX OCR 엔진
│   └── config.py                    # 설정
├── test_images/
│   ├── sample.png
│   └── multilingual.png
├── pyproject.toml
├── README.md
└── CLIENT_GUIDE.md                  # 클라이언트 사용법
```

## 클라이언트 사용법

클아이언트에서 이미지를 본 서버로 전송하는 방법은 `CLIENT_GUIDE.md`를 참고하세요.

## 외부 접근 설정

서버는 기본적으로 `0.0.0.0:8015`에 바인딩되어 동일 네트워크 및 외부(공유기 포트포워딩 후)에서 접근할 수 있습니다.

### 자동 설정 (UPnP)

```bash
bash scripts/setup_external_access.sh
```

이 스크립트는 다음을 수행합니다:
- 로컬 IP 감지
- 공유기 UPnP 포트포워딩 시도
- 재부팅/재연결 시 자동 복구용 LaunchAgent 등록
- macOS 방화벽 예외 명령어 안내

현재 네트워크에서 UPnP가 활성화되어 있지 않으면 스크립트는 수동 설정 안내를 출력합니다.

### 수동 설정

공유기 관리 페이지(`http://172.30.1.254`)에서 다음 포트포워딩을 추가하세요:

```
external 8015 TCP -> 172.30.1.98:8015
```

Mac 로컬 IP가 변경되면 포트포워딩 규칙도 함께 수정해야 합니다.

### macOS 방화벽

방화벽이 활성화되어 있으면 아래 명령어로 허용하세요:

```bash
sudo /usr/libexec/ApplicationFirewall/socketfilterfw --add "$(pwd)/.venv/bin/python3.11"
```

또는 방화벽을 비활성화합니다:

```bash
sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate off
```

### 외부에서 접근 테스트

```bash
curl -X POST http://112.161.192.224:8015/ocr \
  -F "file=@test_images/sample.png"
```

## ONNX Runtime Provider

M1 Mac에서는 기본적으로 `CoreMLExecutionProvider`가 사용 가능합니다. 현재 설정은 CPU/CoreML 모두 사용할 수 있도록 ONNX Runtime의 기본 provider 우선순위를 따릅니다.

```python
import onnxruntime as ort
print(ort.get_available_providers())
```
