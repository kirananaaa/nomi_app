# Server inferensi untuk aplikasi Nomi. Jalankan: python app.py
import io
from flask import Flask, request, jsonify
from PIL import Image, ImageOps
from ultralytics import YOLO

app = Flask(__name__)
model = YOLO("best.pt")

@app.post("/detect")
def detect():
    img = ImageOps.exif_transpose(Image.open(io.BytesIO(request.data)).convert("RGB"))
    w, h = img.size
    r = model.predict(img, conf=0.55, imgsz=640, verbose=False)[0]
    out = []
    for b in r.boxes:
        x1, y1, x2, y2 = b.xyxy[0].tolist()
        out.append({"label": model.names[int(b.cls)], "conf": float(b.conf),
                    "box": [x1 / w, y1 / h, x2 / w, y2 / h]})
    return jsonify(detections=out)

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
