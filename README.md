# Frame2Mesh: 3D Reconstruction from Smartphone Video

Frame2Mesh is an end-to-end pipeline for reconstructing a real object from a smartphone video. For this project, I recorded a stationary shoe while moving the camera around it, then converted the video into a dense point cloud and triangle mesh.

The reconstruction is based on multi-view image evidence from the video. I did not use a generative image-to-3D model to fill in the object.

I chose a black shoe, which turned out to be a challenging subject because much of the surface has weak texture, some areas reflect light, and the laces are thin. The project helped me understand the complete workflow from video capture and camera estimation to dense stereo, point-cloud processing, and mesh reconstruction.

![Final reconstructed shoe mesh](renders/01_left_side_mesh.png)

## Final result

- Source: one smartphone video captured in a full loop around a stationary shoe
- Frames used: 115
- Frames registered by COLMAP: 115/115
- Sparse 3D points: 28,623
- Dense point cloud: about 3.25 million points before cleaning
- Raw mesh: 131,230 vertices and 262,630 faces
- Final cleaned mesh: 131,230 vertices and 215,099 faces
- Final model: [`models/shoe_final_mesh.ply`](models/shoe_final_mesh.ply)
- Full report: [`reconstruction_report.pdf`](reconstruction_report.pdf)

The shoe is recognizable from several angles, including its overall shape, sole, opening, heel loop, and parts of the laces.

## How it works

The main steps were:

1. Record a video while keeping the shoe still.
2. Extract 115 frames using FFmpeg.
3. Use COLMAP to find matching visual points across the frames.
4. Estimate the camera position for every image.
5. Build a sparse 3D reconstruction.
6. Use PyCOLMAP PatchMatch to estimate depth on a Google Colab T4 GPU.
7. Combine the depth maps into a dense point cloud.
8. Remove the floor and background points in MeshLab.
9. Estimate surface normals.
10. Convert the point cloud into a mesh using Screened Poisson reconstruction.
11. Remove unsupported surfaces and floating geometry from the final mesh.

## An important change I made

My first attempt used 198 frames from two different videos. The result contained two overlapping versions of the shoe.

After checking the input, I found that the shoe had moved between the recordings. Multi-view reconstruction assumes that the object remains still while the camera moves, so combining those videos broke that assumption.

I restarted using one consistent video. This gave me fewer frames, but all 115 frames described the same scene and registered successfully. The result improved more from using consistent input than from using more images.

## Mesh cleanup

The raw Screened Poisson mesh contained 262,630 faces.

I manually removed the large unsupported surface underneath the shoe and a few obvious floating parts. The final mesh contains 215,099 faces.

Some noisy areas remain around the laces, heel, and shoe opening. I kept them because removing more geometry could also remove real parts of the shoe.

For the render images, I used MeshLab's Lambertian Radiance Scaling with an enhancement value of 0.5 and double-sided rendering enabled. This only changes how the surface is displayed. It does not add geometry or create a texture.

## Repository structure

```text
.
├── README.md
├── reconstruction_report.md
├── reconstruction_report.pdf
├── models/
│   ├── cleaned_shoe_with_normals.ply
│   ├── shoe_poisson_raw_depth8.ply
│   ├── shoe_final_mesh.ply
│   └── sparse/
├── renders/
│   ├── 01_left_side_mesh.png
│   ├── 02_right_side_mesh.png
│   ├── 03_top_mesh.png
│   └── 04_rear_three_quarter_mesh.png
├── scripts/
│   ├── frame2mesh_single_video_reconstruction.py
│   ├── extract_frames.sh
│   └── run_sparse_colmap.sh
└── video/
    └── video_link.txt
```

Large temporary files such as extracted frames, depth maps, COLMAP databases, and dense stereo workspaces are excluded from Git. They can be recreated using the source video and the provided scripts.

## Tools used

- FFmpeg
- COLMAP
- PyCOLMAP
- Python
- Google Colab with an NVIDIA T4 GPU
- MeshLab

## Reproducing the project

### Extract frames

```bash
bash scripts/extract_frames.sh \
  path/to/video.mp4 \
  data/frames \
  3
```

### Run sparse reconstruction

```bash
bash scripts/run_sparse_colmap.sh \
  data/frames \
  outputs/colmap
```

### Run dense reconstruction

Run the following Python script in a Google Colab GPU runtime after updating the input and output paths:

```text
scripts/frame2mesh_single_video_reconstruction.py
```

The script performs image undistortion, PatchMatch stereo, and point-cloud fusion.

The final point cloud was cleaned and converted into a mesh manually in MeshLab.

## Limitations

The shoe was difficult to reconstruct because it is mostly black, some areas reflect light, and the laces are thin.

The underside was not fully visible in the video, so it could not be reconstructed accurately. The model also does not yet have a verified real-world scale, baked texture map, or simulation-ready collision mesh.

## Future improvements

With another capture, I would use softer lighting, a plain contrasting background, additional low camera angles, and a known-size reference object.

I would also use foreground masks to reduce background points and create a separate simplified mesh for testing in Isaac Sim.
