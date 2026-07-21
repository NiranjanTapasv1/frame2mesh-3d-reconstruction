{\rtf1\ansi\ansicpg1252\cocoartf2867
\cocoatextscaling0\cocoaplatform0{\fonttbl\f0\fswiss\fcharset0 Helvetica;}
{\colortbl;\red255\green255\blue255;}
{\*\expandedcolortbl;;}
\margl1440\margr1440\vieww11520\viewh8400\viewkind0
\pard\tx720\tx1440\tx2160\tx2880\tx3600\tx4320\tx5040\tx5760\tx6480\tx7200\tx7920\tx8640\pardirnatural\partightenfactor0

\f0\fs24 \cf0 #!/bin/bash\
set -e\
\
IMAGE_DIR="$1"\
WORKSPACE="$2"\
\
mkdir -p "$WORKSPACE/sparse"\
\
colmap feature_extractor \\\
  --database_path "$WORKSPACE/database.db" \\\
  --image_path "$IMAGE_DIR" \\\
  --ImageReader.camera_model SIMPLE_RADIAL \\\
  --ImageReader.single_camera 1\
\
colmap sequential_matcher \\\
  --database_path "$WORKSPACE/database.db"\
\
colmap mapper \\\
  --database_path "$WORKSPACE/database.db" \\\
  --image_path "$IMAGE_DIR" \\\
  --output_path "$WORKSPACE/sparse"\
\
colmap model_analyzer \\\
  --path "$WORKSPACE/sparse/0"\
\
echo "Sparse reconstruction saved to: $WORKSPACE/sparse/0"}