#!/bin/bash

# Function definition for root check
root_user_only()
{
if [[ $(id -u) -ne 0 ]]; then
echo "This script must be run as root"
exit 1
fi
}

# -------------------------------------------------------------------
# START OF COMMAND GROUP: The entire script logic is wrapped in { ... }
# -------------------------------------------------------------------
{
echo "Instance name: $Instance_Name"

if [ -z "$jenkinsjob_executed_by" ]
then
export jenkinsjob_executed_by="test"
fi

# ===================================================================
# FIX: Ensure owner email is populated and sanitize it for GCP labels
# ===================================================================
if [ -z "$user_email_id_l" ]; then
    if [ -n "$jenkinsjob_email" ]; then
        export user_email_id_l="$jenkinsjob_email"
    else
        # Fallback if neither primary nor Jenkins email is set
        export user_email_id_l="unknown" 
    fi
fi

# Sanitize the email for use in GCP labels (lowercase, hyphens instead of dots/ats)
owner_label_value=$(echo "$user_email_id_l" | tr '[:upper:]' '[:lower:]' | sed -e 's/[@\.]/-/g')

echo "Owner Email (user_email_id_l): $user_email_id_l"
echo "Sanitized Owner Label Value: $owner_label_value"

echo "Instance_Name : $Instance_Name"
echo "ZONE : $ZONE"
echo "size : $size"

# Determine environment (Nonprod or Prod) and set GCP project and labels
if [ "$proj_env" == "Nonprod" ]; then
echo "$proj_env inside the loop "
 export SCS_GCP_PROJECT="vz-it-np-czwv-dev-vzimage-0"
 gcloud config set project vz-it-np-czwv-dev-vzimage-0
 # Use the SANITIZED owner label
 gcp_labels="bu=gts,env=np,owner=$owner_label_value,role=app,userid=$jenkinsjob_executed_by,vsad=$vsad"
 echo """
 gcloud compute --project=$SCS_GCP_PROJECT instances create $Instance_Name --zone=$ZONE --machine-type=$Machine_Type --subnet=projects/vz-it-np-exhv-sharedvpc-228116/regions/us-east4/subnetworks/shared-np-east-green-subnet-1 --no-address --maintenance-policy=MIGRATE --service-account=sa-dev-czwv-compute-vzimage-0@vz-it-np-czwv-dev-vzimage-0.iam.gserviceaccount.com --scopes=https://www.googleapis.com/auth/cloud-platform --image=$gcp_image_name --image-project=$SCS_GCP_PROJECT --boot-disk-size=$size --boot-disk-kms-key=projects/vz-it-np-d0sv-vsadkms-0/locations/us-east4/keyRings/vz-it-np-kr-gts/cryptoKeys/vz-it-np-kms-czwv --boot-disk-type=pd-balanced --boot-disk-device-name=$Instance_Name --labels=$gcp_labels --reservation-affinity=any
""" > /tmp/gcp_vm_launch_cmd.sh
else
echo "$proj_env inside the else loop "
 export SCS_GCP_PROJECT="vz-it-pr-czwv-vzimage-0"
 gcloud config set project vz-it-pr-czwv-vzimage-0
 # Use the SANITIZED owner label
 gcp_labels="bu=gts,env=pr,owner=$owner_label_value,role=app,userid=$jenkinsjob_executed_by,vsad=$vsad"
echo """
gcloud compute --project=$SCS_GCP_PROJECT instances create $Instance_Name --zone=$ZONE --machine-type=$Machine_Type --subnet=projects/vz-it-pr-exhv-sharedvpc-228020/regions/us-east4/subnetworks/shared-pr-east-green-subnet-1 --no-address --maintenance-policy=MIGRATE --service-account=sa-prod-czwv-compute-vzimage-0@vz-it-pr-czwv-vzimage-0.iam.gserviceaccount.com --scopes=https://www.googleapis.com/auth/cloud-platform --image=$gcp_image_name --image-project=$SCS_GCP_PROJECT --boot-disk-size=$size --boot-disk-kms-key=projects/vz-it-pr-d0sv-vsadkms-0/locations/us-east4/keyRings/vz-it-pr-kr-gts/cryptoKeys/vz-it-pr-kms-czwv --boot-disk-type=pd-balanced --boot-disk-device-name=$Instance_Name --labels=$gcp_labels --reservation-affinity=any
""" > /tmp/gcp_vm_launch_cmd.sh
fi

# Execute the gcloud command
bash -x /tmp/gcp_vm_launch_cmd.sh

echo -e "\n************gcp vm launch Completed********************\n"

# FIX: Using the reliable Instance_Name variable for the ID
myInstanceID=$Instance_Name 
echo "InstanceID : ${myInstanceID}"

# -------------------------------------------------------------------
# !!! ACTIVE LOGGING: This single line is correct.
} | tee -a gcp_vm_launch.log 2> gcp_vm_launch.error
# -------------------------------------------------------------------