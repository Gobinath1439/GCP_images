#!/bin/bash

# Get the OS version passed as a parameter (e.g., rhel8)
os_ver=$1

# 1. IMMEDIATE PARAMETER CHECK
# Ensures the necessary OS version parameter is present.
if [ -z "$os_ver" ]; then
    echo "Error: OS version parameter is missing. Usage: $0 <os_ver>"
    exit 1
fi

# 2. DEFINE UNIQUE LOG FILE
# This uses the os_ver parameter to make the log file unique for parallel runs.
LOG_FILE="gcp_vm_stop_${os_ver}.log"


root_user_only()
{
if [[ $(id -u) -ne 0 ]]; then
echo "This script must be run as root"
exit 1
fi
}

verify_support_os()
{
# Checks the VM OS version (7, 8, or 9) based on the passed parameter.
os_maj=$(echo "$os_ver" | cut -d "." -f 1 | tr -d " ")

# Modified to support versions 7, 8, or 9 based on the original logic
if [[ x$os_maj != x7 ]] && [[ x$os_maj != x8 ]] && [[ x$os_maj != x9 ]]; then
    echo "Non supported VM os_ver ('$os_ver'). This automation supports RHEL/CentOS 7, 8, and 9 VMs."
    exit 1
fi
}


gcp_vm_stop_one()
{
echo -e "\n************gcp vm stopping started for OS: $os_ver ********************\n"

# Checks if the required environment variables were set by the calling wrapper script
if [ -z "$GCP_Instance_Name" ] || [ -z "$Zone" ] || [ -z "$env" ]
then
    echo "Error: Missing required environment variables (GCP_Instance_Name, Zone, or env)."
    echo "These must be set by the calling script."
    exit 1
else
    # Environment variables for proxy
    export http_proxy=http://proxy.ebiz.verizon.com:80
    export https_proxy=http://proxy.ebiz.verizon.com:80
    
    # Source GCP SDK paths (assumes standard location)
    source /apps/gcp/google-cloud-sdk/completion.bash.inc
    source /apps/gcp/google-cloud-sdk/path.bash.inc

# Configure GCP Project based on environment
if [ "$env" == "Nonprod" ]; then
    gcloud config set project vz-it-np-czwv-dev-vzimage-0
else
    echo "ENV: $env"
    gcloud config set project vz-it-pr-czwv-vzimage-0
fi

    echo "Stopping VM $GCP_Instance_Name in zone $Zone for OS $os_ver"
    gcloud compute instances stop -q --zone=$Zone $GCP_Instance_Name
fi

echo -e "\n************gcp vm stopping Completed for OS: $os_ver ********************\n"
}

### MAIN ###
{
echo "" > "$LOG_FILE" # Clear the unique log file

root_user_only
verify_support_os
gcp_vm_stop_one
} | tee -a "$LOG_FILE"