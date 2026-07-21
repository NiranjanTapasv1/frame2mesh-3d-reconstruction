{\rtf1\ansi\ansicpg1252\cocoartf2867
\cocoatextscaling0\cocoaplatform0{\fonttbl\f0\fswiss\fcharset0 Helvetica;}
{\colortbl;\red255\green255\blue255;}
{\*\expandedcolortbl;;}
\margl1440\margr1440\vieww11520\viewh8400\viewkind0
\pard\tx720\tx1440\tx2160\tx2880\tx3600\tx4320\tx5040\tx5760\tx6480\tx7200\tx7920\tx8640\pardirnatural\partightenfactor0

\f0\fs24 \cf0 #!/bin/bash\
set -e\
\
VIDEO_PATH="$1"\
OUTPUT_DIR="$2"\
FPS="$\{3:-3\}"\
\
mkdir -p "$OUTPUT_DIR"\
\
ffmpeg -i "$VIDEO_PATH" \\\
  -vf "fps=$FPS" \\\
  -q:v 2 \\\
  "$OUTPUT_DIR/frame_%04d.jpg"\
\
echo "Frames saved to: $OUTPUT_DIR"}