from pathlib import Path
import shutil
from ultralytics import YOLO


def main() -> None:
    model_path = Path(__file__).parent / "models" / "best.pt"
    model = YOLO(str(model_path))
    exported_dir = Path(model.export(format="saved_model", imgsz=640))

    tflite_files = sorted(exported_dir.rglob("*float32.tflite"))
    if not tflite_files:
        tflite_files = sorted(exported_dir.rglob("*.tflite"))
    if not tflite_files:
        raise FileNotFoundError(
            f"Aucun fichier .tflite trouvé dans {exported_dir}"
        )

    target_dir = (
        Path(__file__).parent.parent / "UI" / "app" / "assets" / "models"
    )
    target_dir.mkdir(parents=True, exist_ok=True)
    target_path = target_dir / "best.tflite"
    shutil.copy2(tflite_files[0], target_path)
    print(f"Modèle exporté vers : {target_path}")


if __name__ == "__main__":
    main()
