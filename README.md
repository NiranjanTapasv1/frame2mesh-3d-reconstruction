# Shoe Reconstruction from a 360° Smartphone Video

This project reconstructs a real shoe as a 3D model using frames from a smartphone video. The geometry is based only on what the camera observed. I did not use a generative image-to-3D model.

My main goal was not simply to produce a good-looking file. I wanted to understand the complete path from video capture to camera estimation, dense depth, a point cloud, and finally a triangle mesh. The result is imperfect, but the shoe is clearly recognizable and every stage is reproducible and explainable.

## Final result

- Input used for the final reconstruction: one 360° video of a stationary shoe
- Extracted frames: 115
- Images registered by COLMAP: 115/115
- Sparse points: 28,623
- Mean reprojection error: approximately 0.85 pixels
- Fused dense point cloud: approximately 3.25 million points before cleaning
- Raw Screened Poisson mesh: 131,230 vertices and 262,630 faces
- Final cleaned mesh: 131,230 vertices and 215,099 faces
- Final mesh: `models/shoe_final_mesh.ply`

The mesh contains vertex colour information, but it does not have a separately baked texture map. It is also not metrically scaled.

## Repository structure

```text
.
├── README.md
├── scripts/
│   ├── Dirac_Single_Video_Reconstruction.ipynb
│   ├── extract_frames.sh
│   └── run_sparse_colmap.sh
├── data/
│   └── frames/
├── models/
│   ├── cleaned_shoe_point_cloud.ply
│   ├── cleaned_shoe_with_normals.ply
│   ├── shoe_poisson_raw_depth8.ply
│   └── shoe_final_mesh.ply
├── renders/
│   ├── 01_left_side_mesh.png
│   ├── 02_right_side_mesh.png
│   ├── 03_top_mesh.png
│   └── 04_rear_three_quarter_mesh.png
├── video/
│   └── video_link.txt
└── writeup/
    └── reconstruction_report.pdf
```

Large temporary outputs such as COLMAP databases, depth maps, normal maps and dense stereo workspaces are excluded from Git. They can be recreated with the scripts and notebook.

## Pipeline in simple words

1. **Capture:** I recorded the shoe while moving the camera around it. The shoe remained stationary.
2. **Frame extraction:** FFmpeg converted the video into a set of still images.
3. **Feature extraction:** COLMAP used SIFT to find repeatable visual points in each image.
4. **Feature matching:** Sequential matching connected features in nearby video frames.
5. **Sparse reconstruction:** COLMAP estimated where the camera was for every frame and triangulated a sparse set of 3D points.
6. **Dense stereo:** PyCOLMAP PatchMatch estimated depth for the registered images on a Google Colab T4 GPU.
7. **Fusion:** The depth maps were combined into one dense coloured point cloud.
8. **Cleaning:** I removed background and floor points in MeshLab and estimated point normals.
9. **Meshing:** Screened Poisson reconstruction converted the oriented points into a triangle surface.
10. **Inspection:** I checked the mesh from several viewpoints and recorded both its strengths and its visible failures.

## Requirements

### Local sparse reconstruction

- FFmpeg
- COLMAP
- Bash

### Dense reconstruction

- Google Colab with an NVIDIA GPU
- Python 3
- `pycolmap-cuda12==4.1.1` (the version used in my run)

### Point-cloud cleaning and meshing

- MeshLab 2025.07 (the version used in my run)

## Reproduction steps

### 1. Extract frames

```bash
bash scripts/extract_frames.sh \
  path/to/video.mp4 \
  data/frames \
  3
```

The third argument is the requested extraction rate in frames per second. Adjust it if the source video has a different duration or motion speed. The final run in this repository used 115 frames.

### 2. Run COLMAP sparse reconstruction

```bash
bash scripts/run_sparse_colmap.sh \
  data/frames \
  outputs/colmap
```

This produces the sparse model in:

```text
outputs/colmap/sparse/0/
```

The reconstruction used the `SIMPLE_RADIAL` camera model and treated all frames as coming from one camera. Sequential matching was chosen because the images came from a video and therefore have a known time order.

### 3. Run dense reconstruction

Open `scripts/Dirac_Single_Video_Reconstruction.ipynb` in Google Colab, select a GPU runtime, and run the cells in order. Update the Google Drive input path if required.

The notebook performs:

- image undistortion at a maximum image size of 1600 pixels;
- PatchMatch stereo with geometric consistency;
- stereo fusion into `single_video_fused.ply`;
- copying the result to Google Drive.

### 4. Clean and mesh in MeshLab

The main MeshLab operations were:

1. Import the fused point cloud.
2. Select and delete background/floor vertices while preserving the shoe.
3. Compute normals for the point set with 20 neighbours.
4. Run **Screened Poisson Surface Reconstruction** with:
   - reconstruction depth: 8;
   - minimum samples: 1.5;
   - interpolation weight: 4;
   - pre-clean enabled;
   - four CPU threads.
5. Inspect the raw Poisson mesh and remove the large unsupported surface underneath the shoe and a few obvious floating parts.
6. Export the final cleaned mesh as `models/shoe_final_mesh.ply` and confirm that it contains 131,230 vertices and 215,099 faces.

The manual cleaning step is described here because it was performed interactively rather than hidden inside code. The four final renders use MeshLab's Lambertian Radiance Scaling with an enhancement value of 0.5 and double-sided rendering enabled. This changes only the display lighting; it does not add geometry or create a texture.

## What worked

- Every frame in the final single-video dataset registered successfully.
- The camera path and sparse reconstruction were stable.
- The dense cloud recovered the overall shoe shape, sole, opening and laces well enough for the object to remain recognizable from multiple viewpoints.
- Reducing the pipeline to one consistent capture fixed the duplicate-object failure from my first attempt.

## Limitations

- The shoe is mostly black, with some shiny and weakly textured areas. Those regions produced uncertain or missing correspondences.
- The underside was not properly observed, so it cannot be reconstructed faithfully.
- Fine structures such as the laces are noisy and incomplete.
- The floor initially produced many more points than I wanted and required manual removal.
- Screened Poisson fills gaps and smooths geometry. Some surfaces in the final mesh are therefore inferred by the surface-reconstruction step rather than directly supported everywhere by dense points.
- The model has no verified metric scale, baked texture map or collision-quality validation.

## Important failed attempt

I initially combined frames from two videos. The shoe had moved between the captures, so COLMAP tried to explain two different object positions inside one static scene. The result contained duplicated shoe geometry. This was a useful failure: multi-view reconstruction assumes that the scene does not change between images. I restarted with one internally consistent video instead of trying to hide the problem during mesh cleaning.

## Possible improvements

With more time, I would use softer and more even lighting, place the stationary shoe against a contrasting non-reflective background, capture additional high and low viewing angles, use masks to suppress the background, include a known-size reference for metric scale, compare more dense-stereo settings, and bake a texture map. I would also inspect watertightness and simplify the final mesh before treating it as a simulation collision asset.

