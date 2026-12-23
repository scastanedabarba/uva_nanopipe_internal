#!/bin/bash
#SBATCH --job-name=nanopipe
#SBATCH --account=amr_services_paid
#SBATCH --partition=standard
#SBATCH --cpus-per-task=2
#SBATCH --mem=16G
#SBATCH --time=48:00:00
#SBATCH --output=nanopipe_controller.%j.log

set -euo pipefail

PIPELINE="/home/sgj4qr/github_repos/uva_nanopipe"
PLASDB="/project/som_infc_dis_mathers/tools/databases/plassembler"

usage() {
    echo "Usage: sbatch submit_nanopipe.slurm {prep|assembly} [-resume]"
}

# Determine pipeline stage
if [[ $# -lt 1 ]]; then
    usage
    exit 1
fi

STEP="$1"
shift

case "$STEP" in
    prep)
        INPUT="prep_input.csv"
        EXTRA_ARGS=()
        ;;
    assembly)
        INPUT="summary/assembly_input.csv"
        EXTRA_ARGS=(--plassembler_db "$PLASDB")
        ;;
    *)
        echo "ERROR: Invalid pipeline stage: $STEP"
        usage
        exit 1
        ;;
esac

# Check input
if [[ ! -s "$INPUT" ]]; then
    echo "ERROR: Input file missing or empty: $INPUT"
    exit 1
fi

mkdir -p logs

# Load dependencies
module purge
module load miniforge
module load nextflow/26.10.5

# Nextflow controller memory
export NXF_OPTS="-Xms512m -Xmx8g"

echo "Start time: $(date)"
echo "Working directory: $PWD"
echo "Pipeline stage: $STEP"
echo "Input: $INPUT"
echo "SLURM job ID: $SLURM_JOB_ID"

# Execute pipeline
nextflow -log "logs/${STEP}.nextflow.log" run \
    "$PIPELINE/main.nf" \
    -ansi-log false \
    -profile slurm,conda \
    -c "$PIPELINE/config/uva.config" \
    --step "$STEP" \
    --input "$INPUT" \
    "${EXTRA_ARGS[@]}" \
    "$@" \
    > "logs/nf_${STEP}.log" 2>&1

echo "End time: $(date)"
