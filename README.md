# BUET-GODOT 3D Generation Research Project

This project is a modular architecture designed to support a research project focused on **3D generation from images and videos**. It features a clear separation of concerns, dividing the interactive frontend viewer from the research/processing backend.

## Architecture

The project consists of two main components:

1. **`godot_app/`**: The frontend interactive 3D viewer built with Godot 4.
2. **`python_backend/`**: The backend machine learning environment containing 3D generation algorithms and python processing scripts.

---

## Getting Started

### 1. Running the Godot Client

The Godot app is the visualizer for the 3D environments.

1. Install [Godot 4.x](https://godotengine.org/download/).
2. Open Godot and click **Import**.
3. Navigate to `godot_app/project.godot` and open it.
4. Press `F5` or click the Play button in the top right to run the application (`Main.tscn` will load by default).
5. Walk around the house using `WASD` and interact with objects.

### 2. Running the Python Backend Server

The backend requires a Python environment for the ML/3D libraries.

1. Ensure you have Python 3.8+ installed.
2. Navigate to the `python_backend` directory:
   ```bash
   cd python_backend
   ```
3. Create and activate a Python virtual environment (Required):
   ```bash
   python -m venv venv
   # On Windows:
   .\venv\Scripts\activate
   # On macOS/Linux:
   source venv/bin/activate
   ```
4. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
5. **Run the API Server** (HTTP approach for Godot connection):
   ```bash
   python src/server.py
   ```
   This will start a FastAPI server at `http://localhost:8000`. You can test it by going to `http://localhost:8000/docs` in your browser.

---

## Future Roadmap
- Update the Godot `HTTPRequest` to send an actual image/video to the Python server (currently it just calls a generic `/generate_house` endpoint).
- Implement real image-to-3D machine learning models (e.g., using LRM, TripoSR, or custom models) into the `src/` directory so they process the requests in `server.py`.
