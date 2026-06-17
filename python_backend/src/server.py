import time
import os
from fastapi import FastAPI, File, UploadFile
from fastapi.responses import JSONResponse
import uvicorn

app = FastAPI(title="3D Generation API", description="API to connect Godot client to Python ML backend")

OUTPUT_DIR = "generated_models"
os.makedirs(OUTPUT_DIR, exist_ok=True)

@app.post("/generate_3d")
async def generate_3d(image: UploadFile = File(...)):
    contents = await image.read()
    print(f"Received image: {image.filename} ({len(contents)} bytes)")
    print("Running 3D generation model...")
    time.sleep(3) 
    
    output_filename = f"{image.filename}_mesh.obj"
    output_path = os.path.abspath(os.path.join(OUTPUT_DIR, output_filename))
    
    with open(output_path, "w") as f:
        f.write("# Dummy 3D model\n")
        
    print(f"Generation complete. Saved to {output_path}")
    return JSONResponse(status_code=200, content={
        "status": "success",
        "message": "3D generation successful",
        "model_path": output_path
    })

def to_linear(c):
    return c ** 2.2

def create_box(pos, size, color_rgb):
    import trimesh
    box = trimesh.creation.box(extents=size)
    box.visual.face_colors = [int(to_linear(color_rgb[0])*255), int(to_linear(color_rgb[1])*255), int(to_linear(color_rgb[2])*255), 255]
    box.apply_translation(pos)
    return box

def create_glass_box(pos, size, color_rgba):
    import trimesh
    box = trimesh.creation.box(extents=size)
    # Glass requires alpha
    box.visual.face_colors = [int(to_linear(color_rgba[0])*255), int(to_linear(color_rgba[1])*255), int(to_linear(color_rgba[2])*255), int(color_rgba[3]*255)]
    box.apply_translation(pos)
    return box

@app.get("/generate_house")
async def generate_house():
    try:
        import trimesh
        import numpy as np
    except ImportError:
        return JSONResponse(status_code=500, content={"status": "error", "message": "trimesh or numpy not installed"})
        
    print("Generating fully furnished house mesh...")
    meshes = []
    
    # Colors
    floor_color = (0.4, 0.25, 0.15)
    ceiling_color = (0.9, 0.9, 0.9)
    wall_color = (0.85, 0.85, 0.8)
    
    # Floor and Ceiling
    meshes.append(create_box([0, -1.0, 0], [20.0, 2.0, 20.0], floor_color))
    meshes.append(create_box([0, 4.0, 0], [20.0, 2.0, 20.0], ceiling_color))
    
    # Outer Walls
    # We build walls out of smaller boxes to simulate windows instead of booleans to ensure stability and speed
    
    # North Wall (z=-7) Size=(20, 5, 2)
    # Windows at x=-4 and x=4, sizes (1.5, 1.2, 2.5), pos y=0.2
    # Instead of booleans, just make it a solid wall. Since booleans might fail without manifold3d fully setup.
    # Actually, we installed manifold3d! Let's try boolean difference if manifold3d is available.
    import trimesh.boolean
    
    north_wall = create_box([0, 1.5, -7.0], [20.0, 5.0, 2.0], wall_color)
    h1 = create_box([-4, 1.7, -7.0], [1.5, 1.2, 2.5], (1,0,0)) # Notice Godot pos for holes was relative, so y=1.5+0.2=1.7
    h2 = create_box([4, 1.7, -7.0], [1.5, 1.2, 2.5], (1,0,0))
    try:
        north_wall = trimesh.boolean.difference([north_wall, h1, h2], engine='manifold')
        north_wall.visual.face_colors = [int(to_linear(wall_color[0])*255), int(to_linear(wall_color[1])*255), int(to_linear(wall_color[2])*255), 255]
    except Exception as e:
        print("Boolean difference failed, keeping solid wall")
    meshes.append(north_wall)
    
    # Glass for North windows
    meshes.append(create_glass_box([-4, 1.7, -7.0], [1.4, 1.1, 0.1], (0.7, 0.9, 1.0, 0.4)))
    meshes.append(create_glass_box([4, 1.7, -7.0], [1.4, 1.1, 0.1], (0.7, 0.9, 1.0, 0.4)))
    
    # South Wall (z=7) Size=(20, 5, 2)
    south_wall = create_box([0, 1.5, 7.0], [20.0, 5.0, 2.0], wall_color)
    h3 = create_box([-4, 1.7, 7.0], [2.0, 1.5, 2.5], (1,0,0)) # y=1.5+0.2=1.7
    h4 = create_box([4, 2.1, 7.0], [0.8, 0.8, 2.5], (1,0,0)) # y=1.5+0.6=2.1
    try:
        south_wall = trimesh.boolean.difference([south_wall, h3, h4], engine='manifold')
        south_wall.visual.face_colors = [int(to_linear(wall_color[0])*255), int(to_linear(wall_color[1])*255), int(to_linear(wall_color[2])*255), 255]
    except Exception as e:
        print("Boolean difference failed, keeping solid wall")
    meshes.append(south_wall)
    
    # Glass for South windows
    meshes.append(create_glass_box([-4, 1.7, 7.0], [1.9, 1.4, 0.1], (0.7, 0.9, 1.0, 0.4)))
    meshes.append(create_glass_box([4, 2.1, 7.0], [0.7, 0.7, 0.1], (0.7, 0.9, 1.0, 0.4)))
    
    meshes.append(create_box([9.0, 1.5, 0], [2.0, 5.0, 20.0], wall_color))
    meshes.append(create_box([-9.0, 1.5, 0], [2.0, 5.0, 20.0], wall_color))
    
    # Interior Walls
    meshes.append(create_box([0, 1.5, -3.75], [0.2, 5.0, 5.5], wall_color))
    meshes.append(create_box([0, 1.5, 3.75], [0.2, 5.0, 5.5], wall_color))
    meshes.append(create_box([0, 3.0, 0], [0.2, 2.0, 2.0], wall_color))
    
    meshes.append(create_box([-6.75, 1.5, 0], [3.5, 5.0, 0.2], wall_color))
    meshes.append(create_box([-1.25, 1.5, 0], [3.5, 5.0, 0.2], wall_color))
    meshes.append(create_box([-4, 3.0, 0], [2.0, 2.0, 0.2], wall_color))
    
    meshes.append(create_box([1.25, 1.5, 0], [3.5, 5.0, 0.2], wall_color))
    meshes.append(create_box([6.75, 1.5, 0], [3.5, 5.0, 0.2], wall_color))
    meshes.append(create_box([4, 3.0, 0], [2.0, 2.0, 0.2], wall_color))
    
    # Furniture
    # Kitchen
    meshes.append(create_box([-7, 0.5, -5], [2, 1, 1], (0.3, 0.3, 0.3)))
    meshes.append(create_box([-5, 1.0, -5.5], [1, 2, 1], (0.9, 0.9, 0.95)))
    
    # Living Room
    meshes.append(create_box([-3.5, 0.01, 3], [4, 0.02, 3], (0.6, 0.2, 0.2)))
    meshes.append(create_box([-3.5, 0.25, 3], [1.2, 0.4, 0.8], (0.4, 0.25, 0.15)))
    meshes.append(create_box([-6, 0.4, 3], [1, 0.8, 2.5], (0.2, 0.4, 0.8)))
    meshes.append(create_box([-0.6, 0.3, 3], [0.8, 0.6, 2], (0.1, 0.1, 0.1)))
    meshes.append(create_box([-0.7, 0.9, 3], [0.1, 0.8, 1.5], (0.02, 0.02, 0.02)))
    meshes.append(create_box([-7.5, 1.2, 1], [0.8, 2.4, 1.0], (0.3, 0.15, 0.05)))
    meshes.append(create_box([-4, 2.7, -0.2], [1.0, 0.3, 0.3], (0.9, 0.9, 0.95)))
    
    # Bedroom
    meshes.append(create_box([6, 0.2, -4], [2, 0.4, 3], (0.4, 0.2, 0.1)))
    meshes.append(create_box([6, 0.5, -4], [1.8, 0.2, 2.8], (0.8, 0.1, 0.1)))
    meshes.append(create_box([2, 1.2, -5.5], [2, 2.4, 1], (0.3, 0.2, 0.1)))
    meshes.append(create_box([4.5, 0.3, -5.5], [0.6, 0.5, 0.6], (0.4, 0.2, 0.1)))
    meshes.append(create_box([4, 2.7, -5.7], [1.0, 0.3, 0.3], (0.9, 0.9, 0.95)))
    
    # Bathroom
    meshes.append(create_box([2, 0.5, 2], [1, 1, 0.8], (0.95, 0.95, 0.95)))
    meshes.append(create_box([2, 0.4, 4], [0.6, 0.8, 1], (0.95, 0.95, 0.95)))
    meshes.append(create_glass_box([6, 1.5, 3], [0.1, 3, 3], (0.7, 0.9, 1.0, 0.5)))
    
    print(f"Concatenating {len(meshes)} meshes...")
    house_mesh = trimesh.util.concatenate(meshes)
    
    # Unmerge vertices to prevent Godot from smooth-shading the 90-degree corners
    house_mesh.unmerge_vertices()
    
    output_filename = "house.glb"
    output_path = os.path.abspath(os.path.join(OUTPUT_DIR, output_filename))
    
    house_mesh.export(output_path)
    print(f"House generation complete. Saved to {output_path}")
    
    godot_path = output_path.replace("\\", "/")
    
    return JSONResponse(status_code=200, content={
        "status": "success",
        "model_path": godot_path
    })

@app.get("/health")
async def health_check():
    return {"status": "ok", "message": "3D Generation Server is running!"}

if __name__ == "__main__":
    print("Starting Godot-Python connection server on http://localhost:8000")
    uvicorn.run("server:app", host="0.0.0.0", port=8000, reload=True)
