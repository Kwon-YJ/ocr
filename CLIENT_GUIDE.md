# OCR 서버 클라이언트 사용법

서버 주소: `http://112.161.192.224:8015`

- 내/외부 IP에 관계없이 동일한 API로 요청합니다.
- 이미지 파일을 `multipart/form-data`로 전송하면 텍스트 영역 좌표, 인식 텍스트, 신뢰도를 반환합니다.

## API 요약

| 항목 | 내용 |
|------|------|
| 메서드 | `POST` |
| 엔드포인트 | `/ocr` |
| Content-Type | `multipart/form-data` |
| 필드명 | `file` |
| 응답 형식 | JSON |

## 응답 JSON 구조

```json
{
  "results": [
    {
      "box": [
        [x1, y1],
        [x2, y2],
        [x3, y3],
        [x4, y4]
      ],
      "text": "인식된 텍스트",
      "score": 0.997
    }
  ]
}
```

- `box`: 텍스트 영역의 4개 꼭짓점 좌표 (좌상단 시계방향)
- `text`: 인식된 문자열
- `score`: 신뢰도 (0.0 ~ 1.0)

## 사용 예시

### cURL

```bash
curl -X POST http://112.161.192.224:8015/ocr \
  -F "file=@sample.png"
```

### Python (requests)

```python
import requests

url = "http://112.161.192.224:8015/ocr"
with open("sample.png", "rb") as f:
    files = {"file": ("sample.png", f, "image/png")}
    response = requests.post(url, files=files)

print(response.status_code)
print(response.json())
```

### Python (httpx)

```python
import httpx

url = "http://112.161.192.224:8015/ocr"
with open("sample.png", "rb") as f:
    files = {"file": ("sample.png", f, "image/png")}
    response = httpx.post(url, files=files)

print(response.json())
```

### JavaScript (fetch)

```javascript
const fs = require("fs");
const FormData = require("form-data");
const fetch = require("node-fetch");

const form = new FormData();
form.append("file", fs.createReadStream("sample.png"));

fetch("http://112.161.192.224:8015/ocr", {
  method: "POST",
  body: form,
})
  .then((res) => res.json())
  .then((data) => console.log(data))
  .catch((err) => console.error(err));
```

### JavaScript (브라우저)

```javascript
const input = document.querySelector('input[type="file"]');
const file = input.files[0];

const formData = new FormData();
formData.append("file", file);

fetch("http://112.161.192.224:8015/ocr", {
  method: "POST",
  body: formData,
})
  .then((res) => res.json())
  .then((data) => console.log(data))
  .catch((err) => console.error(err));
```

### Kotlin / Android (OkHttp)

```kotlin
val file = File("sample.png")
val requestBody = MultipartBody.Builder()
    .setType(MultipartBody.FORM)
    .addFormDataPart(
        "file",
        file.name,
        file.asRequestBody("image/png".toMediaTypeOrNull())
    )
    .build()

val request = Request.Builder()
    .url("http://112.161.192.224:8015/ocr")
    .post(requestBody)
    .build()

OkHttpClient().newCall(request).execute().use { response ->
    println(response.body?.string())
}
```

### Swift (URLSession)

```swift
let url = URL(string: "http://112.161.192.224:8015/ocr")!
var request = URLRequest(url: url)
request.httpMethod = "POST"

let boundary = UUID().uuidString
request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

let fileURL = URL(fileURLWithPath: "sample.png")
let fileData = try Data(contentsOf: fileURL)

var body = Data()
body.append("--\(boundary)\r\n".data(using: .utf8)!)
body.append("Content-Disposition: form-data; name=\"file\"; filename=\"sample.png\"\r\n".data(using: .utf8)!)
body.append("Content-Type: image/png\r\n\r\n".data(using: .utf8)!)
body.append(fileData)
body.append("\r\n".data(using: .utf8)!)
body.append("--\(boundary)--\r\n".data(using: .utf8)!)

let task = URLSession.shared.uploadTask(with: request, from: body) { data, response, error in
    if let data = data {
        print(String(data: data, encoding: .utf8) ?? "")
    }
}
task.resume()
```

## 서버 주소 선택

| 상황 | 주소 예시 |
|------|-----------|
| 같은 기기 | `http://127.0.0.1:8015` |
| 같은 로컬 네트워크 | `http://172.30.1.98:8015` |
| 외부 네트워크 (포트포워딩 후) | `http://112.161.192.224:8015` |

## Health check

```bash
curl http://112.161.192.224:8015/health
```

응답:

```json
{"status":"ok"}
```

## 에러 응답

| 상황 | 상태 코드 | 응답 예시 |
|------|-----------|-----------|
| 이미지가 아닌 파일 | 400 | `{"detail":"Uploaded file must be an image"}` |
| 빈 파일 | 400 | `{"detail":"Empty file"}` |
| OCR 처리 실패 | 500 | `{"detail":"OCR failed: ..."}` |

## 참고

- 지원 이미지 형식: JPEG, PNG, BMP 등 OpenCV/Pillow가 디코딩할 수 있는 형식
- 이미지 크기가 클수록 처리 시간이 증가합니다.
- 인식 언어: 중국어(간체/번체), 영어, 일본어 및 라틴 문자 46개 언어
