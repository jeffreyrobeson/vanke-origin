#!/usr/bin/env bash
set -euo pipefail
export PATH=/opt/node20/bin:/usr/local/bin:/usr/bin:/bin
cd /root/orca-projects/home/vanke-origin
/usr/bin/python3 backend/fetcher.py once
npm run build
echo "refresh done at $(date)"
