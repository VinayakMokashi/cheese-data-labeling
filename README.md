# Tutorial (T6) Cheese App: Data Labeling 

> Based on the AC215 (Harvard) Lecture 11 data labeling tutorial ([dlops-io/data-labeling](https://github.com/dlops-io/data-labeling)). Added here: [changes so it runs in your own GCP project and from Windows](#changes-in-this-version), [running notes](#running-notes) and [findings](#findings). The lecture's second tutorial, data versioning with DVC, is in [cheese-data-versioning](https://github.com/VinayakMokashi/cheese-data-versioning).

In this tutorial, we will set up Label Studio to support the workflow illustrated below:

<img src="data-labeling-flow.png"  width="800">

Label Studio is an open-source data labeling tool that supports multiple data types, including text, images, and audio. It allows users to create labeled datasets for machine learning models through an interactive web interface.

And of course, we will run Label Studio within a container to keep the setup isolated and manageable.

## Prerequisites

* Have Docker installed
* Cloned this repository to your local machine https://github.com/dlops-io/data-labeling

#### Ensure Docker Memory

- To make sure we can run multiple container go to Docker>Preferences>Resources and in "Memory" make sure you have selected > 4GB

## Cheese App: Data Labeling

In this tutorial, we will set up a data labeling (Label Studio) web app for the cheese app. The entire environment will run inside containers using Docker. Since the app is accessed through a web browser, it's more convenient to run the container on your laptop.

**In order to complete this tutorial you will need your own GCP account setup.**


## Setup GCP Credentials

Next step is to enable our container to have access to GCP Storage buckets. 

### Create a local **secrets** folder

It is important to note that we do not want any secure information in Git. So we will manage these files outside of the git folder. At the same level as the `data-labeling` folder create a folder called **secrets**

Your folder structure should look like this:

```
   |-data-labeling
   |-secrets
```

### Setup GCP Service Account

- To set up a service account, go to the [GCP Console](https://console.cloud.google.com/home/dashboard), search for "Service accounts" in the top search box, or navigate to "IAM & Admin" > "Service accounts" from the top-left menu. 
- Create a new service account called "data-service-account." 
- In "Grant this service account access to project" select "Cloud Storage" > "Storage Admin".
- This will create a service account.
- Click in service account and navigate to the tab "KEYS"
- Click in the button "ADD Key (Create New Key)" and Select "JSON". This will download a private key JSON file to your computer. 
- Copy this JSON file into the **secrets** folder and rename it to `data-service-account.json`.

### Attaching GCP Credentials to the Container

- To configure GCP credentials within a container, we need to set the `GOOGLE_APPLICATION_CREDENTIALS` environment variable to point to the path of the secrets file. 
- This is done by setting `GOOGLE_APPLICATION_CREDENTIALS` to `/secrets/data-service-account.json` when running the container. 
- This is handled in the docker-shell scripts (You do not have to do anything here).

## Prepare Dataset

In this step we will assume we have already collected some data for the cheese app. The images are of various cheeses belonging to either `brie`, `gouda`, `gruyere`, `parmigiano` type. None of the images are labeled and our task here is to use label studio to manage labeling of images.

### Download data

- Download the unlabeled data from [here](https://github.com/dlops-io/datasets/releases/download/v4.0/cheeses_unlabeled.zip)
- Extract the zip file

### Create GCS Bucket

- Go to `https://console.cloud.google.com/storage/browser`
- Create a bucket `cheese-app-data-demo` (REPLACE WITH YOUR BUCKET NAME). Keep the defaults
- Create a folder `cheeses_unlabeled` inside the bucket
- Create a folder `cheeses_labeled` inside the bucket

### Upload data to Bucket

- Upload the images from your local folder into the folder `cheeses_unlabeled` inside the bucket

## Run Label Studio Container

We will be using a pre-built container from DockerHub, `heartexlabs/label-studio:latest`, so there's no need to build the image—just run it. We'll configure the network ports, set `GOOGLE_APPLICATION_CREDENTIALS`, and adjust a few other environment variables. For more details, refer to the `docker-shell.sh` script.

### Run `docker-shell.sh` 

Based on your OS, run the startup script to running the container easy

- Make sure you are inside the `data-labeling` folder and open a terminal at this location
- Run `sh docker-shell.sh` 

This will run our Label Studio container in the background. Note that you won't see an interactive window, as we'll be interacting with Label Studio through a browser.

To verify that the container is running, open another terminal and run docker container ls. You should see something similar to this:

```
CONTAINER ID   IMAGE                             COMMAND                  CREATED              STATUS              PORTS                                                      NAMES
data-labeling-data-label-cli-run
4ab1ec940b4a   heartexlabs/label-studio:latest   "./deploy/docker-ent…"   2 days ago           Up 2 days           0.0.0.0:8080->8080/tcp                                     data-label-studio
```




## Setup Label Studio

### Create Annotation Project

Here we will setup the Label Studio App to user our cheese images so we can annotate them. 

- Run the Label Studio App by going to `http://localhost:8080/`
- Login with `pavlos@seas.harvard.edu` / `awesome`, use the credentials in the docker compose file that you used
- Click `Create Project` to create a new project
- Give it a project name and save it
- Skip `Data Import` tab and go to `Labeling Setup`
- Select Template: `Computer Vision > Image Classification`
- Remove the default label choices and add: `brie`, `gouda`, `gruyere`, `parmigiano`
- Save

### Configure Cloud Storage

Next we will configure Label Studio to read images from a GCS bucket and save annotations to a GCS bucket

- Go the project created in the previous step
- Click on `Settings` and select `Cloud Storage` on the left options
- Click `Add Source Storage`
- Then in the popup for storage details:
  - Storage Type: `Google Cloud Storage`
  - Storage Title: `Cheese Images`
  - Bucket Name: `cheese-app-data-demo` (REPLACE WITH YOUR BUCKET NAME)
  - Bucket Prefix: `cheeses_unlabeled`
  - Import Method: Select `Files - Automatically creates a task for each storage object (e.g. JPG, MP3, TXT)`
  - Enable: Treat every bucket object as a source file
  - Enable: Use pre-signed URLs
  - Ignore: Google Application Credentials
  - Ignore: Google Project ID
- You can `Check Connection` to make sure your connection works
- Click `Add Storage` to save your changes
- Click `Sync Storage` to start syncing from the bucket to label studio

- Click `Add Target Storage` 
- Then in the popup for storage details:
  - Storage Type: `Google Cloud Storage`
  - Storage Title: `Cheese Images`
  - Bucket Name: `cheese-app-data-demo` (REPLACE WITH YOUR BUCKET NAME)
  - Bucket Prefix: `cheeses_labeled`
  - Ignore: Google Application Credentials
  - Ignore: Google Project ID
- You can `Check Connection` to make sure your connection works
- Click `Add Target Storage` to save your changes

### Enable cross-origin resource sharing (CORS)

At this point, you will notice that you can't access the images and instead receive an error message related to CORS.

In addition to authentication, GCP buckets restrict access from domains that can't be resolved via reverse DNS lookup. Since we are running Label Studio on localhost, GCP blocks access due to these default restrictions.

CORS, or **Cross-Origin Resource Sharing**, controls which domains can access resources from a different domain. In this case, we need to allow localhost (or from anywhere) to access the GCP bucket.

Unfortunately, there's no direct way to configure CORS for this use case through the GCP web interface—it must be done programmatically.

As a result, we need to set up another container to handle the CORS configuration.

Luckily, our senior engineers have set up things for you. 
The Dockerfile, Pipfiles and docker-CLI.sh is available for you. 

- Change the bucket name in `docker-shell-CLI.sh` 
- Run `docker-shell-CLI.sh` to enter a container where you can execute `cli.py`. 
- Go docker container that you just run
- Run `python cli.py -c`
- To view the CORs settings, run `python cli.py -m`

  

### Annotate Data

Now go back into the newly create project in Label Studio and you should see the images automatically pulled in from the GCS Cloud Storage Bucket

- Click on an item in the grid to annotate using the UI
- Repeat for a few of the images

Here are some examples of cheeses and their labels:
<img src="cheeses-labels.png"  width="500">

### View Annotations in GCS Bucket

- Go to `https://console.cloud.google.com/storage/browser`
- Go into the `cheese-app-data-demo` (REPLACE WITH YOUR BUCKET NAME) and then into the folder `cheeses_labeled`
- You should see some json files corresponding to the images in the `cheeses_unlabeled` that have been annotated
- Open a json file to see what the annotations look like

### View Annotations using CLI

The `cli.py` script also offers the functionality to programmatically view the annotations.

- Get the API key from Label studio for programatic access to data
- Go to User Profile > Account & Settings
- You can copy the Access Token from this screen
- Use this token as the -k argument in the following command line calls
- Go to the shell where ran the docker container (within the container)
- Run `python cli.py -p -k` followed by your Access Token. This will list out your projects
- Run `python cli.py -t -k` followed by your Access Token. This will list some tasks from the first project

You will see the some json output of the annotations for each image that is being stored in Label Studio

```
Annotations: [{'id': 5, 'created_username': ' pavlos@seas.harvard.edu, 1', 'created_ago': '1\xa0hour, 53\xa0minutes', 'completed_by': 1, 'result': [{'value': {'choices': ['amanita']}, 'id': 'qHjUzqXO6W', 'from_name': 'choice', 'to_name': 'image', 'type': 'choices', 'origin': 'manual'}], 'was_cancelled': False, 'ground_truth': False, 'created_at': '2023-09-06T17:33:08.558474Z', 'updated_at': '2023-09-06T17:33:08.558492Z', 'draft_created_at': None, 'lead_time': 5.981, 'import_id': None, 'last_action': None, 'task': 1, 'project': 1, 'updated_by': 1, 'parent_prediction': None, 'parent_annotation': None, 'last_created_by': None}]

Annotations: [{'id': 1, 'created_username': ' pavlos@seas.harvard.edu, 1', 'created_ago': '1\xa0hour, 55\xa0minutes', 'completed_by': 1, 'result': [{'value': {'choices': ['amanita']}, 'id': 'Hp3wZORhBI', 'from_name': 'choice', 'to_name': 'image', 'type': 'choices', 'origin': 'manual'}], 'was_cancelled': False, 'ground_truth': False, 'created_at': '2023-09-06T17:31:04.307102Z', 'updated_at': '2023-09-06T17:31:04.307117Z', 'draft_created_at': None, 'lead_time': 11.197, 'import_id': None, 'last_action': None, 'task': 2, 'project': 1, 'updated_by': 1, 'parent_prediction': None, 'parent_annotation': None, 'last_created_by': None}]
```

### 🎉 Congratulations we just setup Label Studio and was able to annotate some data with it




## Extra: Using docker-compose to run both containers 

You may have noticed that we run the containers one after another. Often, we need to run multiple containers sequentially or as a bundle. Docker Compose provides this functionality, allowing us to manage multiple containers easily. Refer to the lecture notes for more details.

You can now stop all containers and run them together using `docker-shell-compose.sh`



Note: 

To stop a running Docker container, you can use the following command 
`docker stop <container_name_or_id>`

Replace <container_name_or_id> with the actual container name or ID, which you can find by running: 

`docker ps`

---

---

---



## Docker Cleanup

To make sure we do not have any running containers and clear up an unused images

* Run `docker container ls`
* Stop any container that is running
* Run `docker system prune`
* Run `docker image ls`

---

## Changes in this version

Each change is marked `# CHANGED` in the file.

- `docker-shell.sh`: Label Studio is published on `127.0.0.1:8080` only (was `8080:8080`, which makes it and its
  default login reachable from the whole network); `GCP_PROJECT="harvard-mlops"` (my project); `MSYS_NO_PATHCONV=1`
  so Git Bash on Windows doesn't rewrite the container paths.
- `docker-shell-CLI.sh`: my project and bucket (`harvard-mlops`, `harvard-mlops-cheese-labeling`) instead of the
  course's; this folder is mounted at `/app` (was `../data-labeling`, see [finding 4](#findings)); `-ti` only when
  there is a terminal, so commands can be piped in; `MSYS_NO_PATHCONV=1`.
- `docker-compose.yml`: the same project, bucket, `127.0.0.1` and `/app` changes; the obsolete `version: "3.8"` dropped.
- `docker-shell-compose.sh`: `-T` when commands are piped in; `MSYS_NO_PATHCONV=1`.
- New `scripts/`, run from the repo folder:
  - `prepare_dataset.sh`: "Prepare Dataset" with gcloud: the bucket, its two folders (made the way the console makes
    them) and the upload of the unzipped images from `../dataset/cheeses_unlabeled`.
  - `cli_with_token.sh`: "View Annotations using CLI" without copying the token by hand: it reads your API token from
    Label Studio's database and masks it in the output.
  - `compose_check.sh`: "Extra: Using docker-compose" without a terminal: checks the bucket and Label Studio from the
    CLI container.
- New `logs/`: the run's logs 02–09, with local paths masked and the default login replaced.
- New `.gitattributes`: shell scripts keep LF line endings in a Windows clone. With CRLF, `docker-entrypoint.sh`
  fails inside the container.

To use your own project, change `harvard-mlops` and the bucket name in `docker-shell.sh`, `docker-shell-CLI.sh`,
`docker-compose.yml` and `scripts/prepare_dataset.sh`. This run's bucket, service account and key are deleted once it
is published, so the scripts need your own.

## Running notes

Run on 2027-01-01 on Windows 11 with Docker Engine 29.8.1 (Docker Desktop 4.93.0, WSL 2) and Git Bash, in GCP project
`harvard-mlops`.
The scripts ran from copies kept outside the clone (the logs show those paths); the changes are the same.

- **Prerequisites:** Docker Desktop had 7.4 GiB of memory. With the WSL 2 backend there is no memory slider;
  `docker info` shows the amount.
- **Setup GCP Credentials:** service account `data-service-account` with Storage Admin and a JSON key in `../secrets/`
  (log 02). Storage Admin on the project also covers the project's other buckets; a grant on the one bucket would be
  tighter.
- **Prepare Dataset:** 21 images from `cheeses_unlabeled.zip`. The zip also holds a `__MACOSX` folder of macOS
  metadata files, left out so they aren't uploaded as images. Bucket `harvard-mlops-cheese-labeling` with
  `cheeses_unlabeled/` and `cheeses_labeled/` (log 03).
- **Run Label Studio:** `heartexlabs/label-studio:latest` was Label Studio 1.23.0 (1.5 GB); `/health` answered UP on
  `127.0.0.1:8080` (log 04).
- **Create Annotation Project:** the template picked in the "Create Project" dialog didn't stick; the labeling
  config stayed `<View></View>`. Setting it afterwards worked: project Settings → Labeling Interface → Browse
  Templates → Computer Vision → Image Classification, with the choices brie, gouda, gruyere and parmigiano.
- **Configure Cloud Storage:** source prefix `cheeses_unlabeled` with Import Method "Files" gave 21 tasks (the folder
  objects are skipped); target prefix `cheeses_labeled`.
- **Enable CORS:** the task thumbnails stayed broken until `python cli.py -c` set the bucket's CORS rule (log 05).
  Label Studio loads each image with `crossorigin="anonymous"` through a redirect to a signed GCS URL.
- **Annotate Data:** 6 images labeled (3 brie, 2 gouda, 1 parmigiano); a photo of a potato gratin was skipped. Each
  annotation was written to the bucket at once, as `cheeses_labeled/1` to `/6` (log 06).
- **View Annotations using CLI:** `cli.py -p -k` and `-t -k` got HTTP 401 (log 07) until Legacy Tokens were turned on
  ([finding 1](#findings)); then 1 project, 21 tasks, 6 labeled, and the six annotation records (log 08).
- **Extra: docker-compose:** both services started; the CLI container reached the bucket and Label Studio by its
  service name, and the project, labels and settings carried over (log 09).

## Findings

1. **Label Studio 1.23 differs from the README**, which was written for an older release. Cloud Storage is a 4-step
   wizard, and its Import Method defaults to "Tasks" (images need "Files"). Legacy API tokens are off by default, so
   `cli.py ... -k <token>` gets 401 until Organization → API Tokens Settings → Legacy Tokens is turned on. Annotation
   files have no `.json` extension. The target storage card only appears after a page reload.
2. **The course repo's scripts use the course's project and bucket** (`ac215-project`, `cheese-app-data-demo`). Run as
   they are, they would point your containers at someone else's resources. Changed here to mine.
3. **The course repo publishes Label Studio on all interfaces** (`8080:8080`) with a known default login, so anyone on
   the same network can reach it while it runs. `127.0.0.1:8080:8080`, used here, keeps it on your machine.
4. **The course repo mounts `/app` from `../data-labeling`** in `docker-shell-CLI.sh` and `docker-compose.yml`. In a
   clone whose folder has another name, such as this repo's, `/app` is an empty folder and `cli.py` is missing. Here
   the scripts mount their own folder.
5. **`docker system prune`** (Docker Cleanup) removes every stopped container, unused network and the build cache on
   the machine, other projects' included. Removing this tutorial's containers and images by name is safer.
6. **Label Studio's web page sends error telemetry to Sentry** (`browser.sentry-cdn.com`, `o227124.ingest.sentry.io`).
7. **On Windows (Git Bash)** the scripts need `MSYS_NO_PATHCONV=1`, or Git Bash rewrites `/secrets` and the other
   container paths; `-ti` needs a real terminal; and without `.gitattributes` a clone gets CRLF scripts, which break
   the container's entrypoint.
