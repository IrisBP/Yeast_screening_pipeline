#!/bin/bash

#SBATCH --account=es_biol
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=5
#SBATCH --time=04:00:00
#SBATCH --mem-per-cpu=20000
#SBATCH --output=/cluster/scratch/ibarbier/slurm_out/slurm-%j.out
#SBATCH --error=/cluster/scratch/ibarbier/slurm_out/slurm-%j.err

#================ Experimental day =======================
# extract from command line 
# sbatch --array=[1-3] --output="/cluster/home/ibarbier/test_out/result.%A.%a" --wrap="sbatch /cluster/home/ibarbier/test.sh \$SLURM_ARRAY_TASK_ID 20260427_phenix1_screen_5nM_3.3"
EXP_DAY=$2
echo "------------ $EXP_DAY ------------"


#================ EXP ID =======================
# extracting the experimental ID from the name of the experimental day 
IFS="_" read -r date scope screen conc expID  <<< "$EXP_DAY"
IFS="." read -r p rep  <<< "$expID"

EXP_ID="p${p}rep${rep}"


#============= Path Variables =============
# path to the various directory required for the pipeline 
WORKDIR="/cluster/scratch/ibarbier/$EXP_DAY/"
RESULTSDIR="${WORKDIR}PIFIA/"
IMGDIR="${WORKDIR}Images/"
MASKDIR="${WORKDIR}masks/"

CODEDIR="/cluster/home/ibarbier/Yeast_screening_pipeline"

POS_ARRAY="${WORKDIR}arrayID.csv"

CODEFILE="${CODEDIR}/python_scripts/P6_PIFIA.py"
CROPSIZE=128 
DO_MASK="True"
echo "running ${CODEFILE}"
echo "Crop size = ${CROPSIZE} - Masking = ${DO_MASK}"

#================ Conda environment =======================
# activate the conda environment 
source ~/.bashrc
conda activate /cluster/home/ibarbier/miniconda3/envs/pipeline

# check that the conda environment has been activated properly
echo "Conda environment currently activated: "
echo "-- $CONDA_DEFAULT_ENV"



#================ Position =======================

# extracting the position from the corresponding row in the position array file 
# extract the position to look at from the $SLURM_ARRAY_TASK_ID
# $1 = $SLURM_ARRAY_TASK_ID 
job_nb=$1
echo "Array task ID: $job_nb"

start=$((job_nb*48))
end=$((start+47))
echo "Starting position: $start"
echo "Ending position: $end"

for line in $(seq $start $end);
do 
    echo "Extracting position from line $line"
    POS=$(awk -v var1=$line -F ',' 'NR ==var1  { print $1 }' $POS_ARRAY)
    echo "Currently looking at position $POS"


    DESDIR="${WORKDIR}Results/${POS}/${POS}_description.csv"
    echo "$DESDIR"

    #================ Script =======================
    # activate the conda environment 
    source ~/.bashrc
    conda activate /cluster/home/ibarbier/miniconda3/envs/pifia

    # check that the conda environment has been activated properly
    echo "Conda environment currently activated: "
    echo "-- $CONDA_DEFAULT_ENV"

    now="$(date +"%T")"
    echo "Start time : $now"

    # start the snakemake pipeline 
    python $CODEFILE -i $IMGDIR -d $DESDIR -o $RESULTSDIR -m $MASKDIR -c $CROPSIZE -dm $DO_MASK

    now="$(date +"%T")"
    echo "End time : $now"
done 
