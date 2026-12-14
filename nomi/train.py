# Latih YOLO11n pada dataset Rupiah. Jalankan: python train.py
from pathlib import Path
from ultralytics import YOLO

DATASET = Path("dataset").resolve()  # folder hasil ekstrak zip Roboflow
cfg = DATASET / "nomi.yaml"
cfg.write_text(f"""path: {DATASET}
train: train/images
val: valid/images
test: test/images
nc: 7
names: ['1000','10000','100000','2000','20000','5000','50000']
""")

model = YOLO("yolo11n.pt")
model.train(data=str(cfg), epochs=50, imgsz=640, batch=16, project="runs", name="nomi")

best = YOLO("runs/nomi/weights/best.pt")
for split in ("val", "test"):
    m = best.val(data=str(cfg), split=split)
    print(f"[{split}] mAP@0.5={m.box.map50:.3f}  P={m.box.mp:.3f}  R={m.box.mr:.3f}")
print("Salin runs/nomi/weights/best.pt ke folder server/")
