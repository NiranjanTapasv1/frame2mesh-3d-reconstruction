# Reconstructing One Shoe from a Smartphone Video

## What I was trying to do

My goal was to build a 3D mesh from a video that I recorded myself, using only details that were actually visible in the video. I did not use an image-to-3D model to guess the missing parts.

I chose a black Under Armour shoe. A shoe is rigid, which is useful for reconstruction, but this particular shoe was not as easy as I first expected. Much of it is black, some parts reflect light, and the laces are thin. These details gave me a useful test because they showed very clearly where multi-view reconstruction works and where it begins to struggle.

The full process was: extract frames from the video, estimate the camera position for every frame, calculate depth from the overlapping views, join the depth maps into a dense point cloud, remove the background, and turn the remaining points into a triangle mesh.

## Capture and camera reconstruction

For my final run, I used one 360-degree video and extracted 115 frames. The shoe stayed in the same position while I moved the phone around it. I used COLMAP with the `SIMPLE_RADIAL` camera model and one shared camera because every frame came from the same phone video. I used SIFT features and sequential matching. Sequential matching made sense here because nearby video frames already have a large amount of overlap.

COLMAP registered all 115 frames. It produced 28,623 sparse 3D points, with a mean reprojection error of about 0.85 pixels. I did not treat that number as proof that the shoe was finished. I used it as a checkpoint. I checked that the camera path formed a sensible loop, that all frames were part of one model, and that the shoe could already be recognized in the sparse points. Once those checks looked right, I moved to the more expensive dense stage.

## From sparse points to a mesh

I ran the sparse steps on my Mac. The dense stereo step needed CUDA, so I moved the registered model and images to Google Colab and used a T4 GPU with PyCOLMAP.

First, I undistorted the images and limited the maximum image size to 1600 pixels. This was a decision based on the compute I had: it kept the run manageable while still retaining enough detail for the shoe. PatchMatch stereo then estimated depth and surface direction from the different views. I enabled geometric consistency because I wanted a depth estimate to agree across neighbouring views, rather than trusting a match seen in only one pair of images.

Stereo fusion joined the depth maps into `single_video_fused.ply`. The original fused cloud was about 87.7 MB and contained roughly 3.25 million points. It clearly contained the shoe, but it also contained a large amount of floor and background. I cleaned it in MeshLab from several angles. I worked slowly here because an aggressive rectangular selection could easily remove the heel, lace loops, or edge of the sole along with the floor. The cleaned cloud had about 379,000 points.

I then calculated normals using 20 neighbouring points. In simple terms, each normal says which way the local surface is facing. Screened Poisson uses those directions, together with the point positions, to build a continuous surface. I used reconstruction depth 8, minimum samples 1.5, interpolation weight 4, pre-clean enabled, and four CPU threads. After the final manual cleanup, the submitted mesh, `shoe_final_mesh.ply`, contains 131,230 vertices and 215,099 faces.

I kept the fused cloud, the cleaned point cloud with normals, the raw Poisson mesh, and the final cleaned mesh as separate files. This makes the work easier to check and also shows what changed at each stage instead of hiding everything behind one final file.

To make the mesh easier to inspect, I used MeshLab's Lambertian Radiance Scaling with an enhancement value of 0.5 and double-sided rendering enabled. This only changes how the surface is displayed; it does not add geometry or create a texture. I used it because the black shoe was difficult to read clearly with MeshLab's default lighting.

The four submitted render files are `01_left_side_mesh.png`, `02_right_side_mesh.png`, `03_top_mesh.png`, and `04_rear_three_quarter_mesh.png`.

## The mistake that changed my approach

My first reconstruction used 198 frames taken from two videos. The result showed two overlapping shoes. I initially thought I had selected the wrong settings or needed to crop the point cloud more carefully. After looking back at the input, I found the real problem: the shoe had moved between the two recordings.

That breaks a basic assumption of this method. COLMAP expects the scene to stay still while the camera moves. When I combined the videos, the background said that the camera was moving around one scene, but the shoe appeared in two different positions. The duplicate shoe was therefore not something I could honestly repair at the final meshing stage.

I restarted with only the stronger single video. This left me with fewer frames, but every frame described the same scene. That decision improved the reconstruction more than adding extra images did. It taught me not to judge a dataset only by its size. Consistent observations matter more.

I also ran into compute limits. Some dense stereo runs took close to an hour, and free Colab GPU sessions disconnected after I reached the usage limit. I saved the sparse model and other intermediate results before long runs. Separating the stages meant that a Colab failure cost me one stage, not the whole reconstruction.

## My honest assessment of the result

I am happy that the reconstruction is clearly the shoe I recorded. Its length, overall shape, sole, opening, heel loop, and parts of the laces can be recognized from several sides. Registering all 115 frames was also a good sign that the final capture was consistent.

After Screened Poisson reconstruction at depth 8, the raw mesh contained 262,630 faces. I manually removed the large unsupported surface underneath the shoe and a few obvious floating parts. The final mesh contains 215,099 faces. Some noisy areas remain around the laces, heel, and shoe opening. I kept them because more aggressive deletion could remove parts that genuinely belong to the shoe.

At the same time, I would not present this as an accurate scan of every part of the shoe. The outside shape is much stronger than the small details. The black upper gives fewer stable features, and highlights move across the shiny material as the camera moves. A matching algorithm may see those changing highlights as image detail even though they are not fixed points on the shoe. The thin laces also hide one another and are only a few pixels wide in some frames, which explains much of the noise around them.

The bottom of the shoe was not properly visible, so any closed surface there would be filled in by the meshing method rather than measured from the video. Poisson reconstruction also tends to close holes and smooth weak areas. That is useful for producing a surface, but it does not mean every triangle is supported equally well by the images.

For those reasons, I consider the point cloud and mesh a useful first reconstruction, but not yet a metrically accurate model or a safe collision mesh. The result tells me that the camera estimation and most of the visible outer shape worked. It also tells me exactly where the capture did not provide enough evidence. I would rather state those limits clearly than hide them with more smoothing.

## What I would do with one more week

I would spend the week improving the evidence going into the pipeline and then measuring whether each change actually helped.

First, I would make one controlled recapture. The shoe would remain fixed on a small, stable support, with soft lighting that does not create moving highlights. I would record two slow loops: one slightly above the shoe and one lower down for the sole and heel. I would keep the capture to roughly 80--120 sharp, well-overlapped frames instead of adding every possible frame. I would place a known-length marker beside the shoe so that I could scale the final model and check its length against a real measurement.

Second, I would create a foreground mask for the shoe and use it during reconstruction or before point-cloud fusion. This would stop the textured floor from becoming the easiest part of the scene to reconstruct and would reduce the amount of manual cropping. I would keep the current run as a baseline, then compare it with the masked run using the same settings. I would compare registered-frame count, reprojection error, fused point count, unwanted background, and visible holes. This is a small experiment I could finish and explain, rather than changing several settings without knowing which change helped.

If the new geometry is better, I would produce two final assets: a detailed visual mesh and a simplified watertight collision mesh. I would scale both using the reference measurement, check the collision mesh for open boundaries and self-intersections, and load it into Isaac Sim. A simple drop and contact test would show whether the collision shape behaves sensibly or catches on noisy triangles. Texture baking would come after the geometry check, not before it.

This plan is realistic for one week because it does not restart the project with a completely different method. It improves the parts that caused the current errors, gives me a direct comparison with this result, and finishes with a test that matters for a real simulation asset.
