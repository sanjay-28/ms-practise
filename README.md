# AZ-900 Study Site — Cloud Run Deployment Guide

A static website with 300 AZ-900 exam Q&As, deployed on Google Cloud Run via Cloud Build CI/CD.

## File Structure

```
az900-site/
├── index.html        ← The entire website (all 300 Q&As, search, filter)
├── Dockerfile        ← Builds nginx container
├── nginx.conf        ← nginx config (listens on port 8080 for Cloud Run)
├── cloudbuild.yaml   ← Cloud Build CI/CD pipeline
└── README.md         ← This guide
```

---

## Step 1 — Prerequisites

Install these tools on your machine:

```bash
# Install Google Cloud SDK
# https://cloud.google.com/sdk/docs/install

# Verify installation
gcloud --version
git --version
docker --version   # Optional — Cloud Build handles this
```

---

## Step 2 — Create a GCP Project

```bash
# Login to Google Cloud
gcloud auth login

# Create a new project (or use existing)
gcloud projects create az900-study-site --name="AZ900 Study Site"

# Set the project
gcloud config set project az900-study-site

# Enable billing on the project (required for Cloud Run)
# Go to: https://console.cloud.google.com/billing
```

---

## Step 3 — Enable Required APIs

```bash
gcloud services enable \
  cloudbuild.googleapis.com \
  run.googleapis.com \
  containerregistry.googleapis.com \
  artifactregistry.googleapis.com
```

Wait ~1 minute for APIs to enable.

---

## Step 4 — Push Code to GitHub / Cloud Source Repository

### Option A — GitHub (recommended)

```bash
# Initialize git repo
cd az900-site
git init
git add .
git commit -m "Initial commit: AZ-900 study site"

# Create repo on GitHub and push
git remote add origin https://github.com/YOUR_USERNAME/az900-study-site.git
git branch -M main
git push -u origin main
```

### Option B — Cloud Source Repositories

```bash
# Create repo in GCP
gcloud source repos create az900-study-site

# Push to Cloud Source Repos
cd az900-site
git init
git remote add google https://source.developers.google.com/p/YOUR_PROJECT_ID/r/az900-study-site
git add .
git commit -m "Initial commit"
git push google main
```

---

## Step 5 — Grant Cloud Build Permissions

Cloud Build needs permission to deploy to Cloud Run:

```bash
# Get your project number
PROJECT_NUMBER=$(gcloud projects describe $(gcloud config get-value project) --format='value(projectNumber)')

# Grant Cloud Run Admin role to Cloud Build service account
gcloud projects add-iam-policy-binding $(gcloud config get-value project) \
  --member="serviceAccount:${PROJECT_NUMBER}@cloudbuild.gserviceaccount.com" \
  --role="roles/run.admin"

# Grant Service Account User role
gcloud projects add-iam-policy-binding $(gcloud config get-value project) \
  --member="serviceAccount:${PROJECT_NUMBER}@cloudbuild.gserviceaccount.com" \
  --role="roles/iam.serviceAccountUser"
```

---

## Step 6 — Connect Cloud Build to GitHub

1. Go to [Cloud Build Console](https://console.cloud.google.com/cloud-build/triggers)
2. Click **Connect Repository**
3. Select **GitHub** as source
4. Authenticate with GitHub
5. Select your `az900-study-site` repository
6. Click **Connect**

---

## Step 7 — Create Cloud Build Trigger

```bash
# Create trigger from Cloud Shell or CLI
gcloud builds triggers create github \
  --repo-name="az900-study-site" \
  --repo-owner="YOUR_GITHUB_USERNAME" \
  --branch-pattern="^main$" \
  --build-config="cloudbuild.yaml" \
  --name="deploy-on-push"
```

Or via Console:
1. Go to Cloud Build → Triggers → **Create Trigger**
2. Name: `deploy-on-push`
3. Event: **Push to a branch**
4. Branch: `^main$`
5. Configuration: **Cloud Build configuration file** → `cloudbuild.yaml`
6. Click **Create**

---

## Step 8 — First Deployment

### Trigger via git push:
```bash
git push origin main
# Cloud Build will automatically build and deploy!
```

### Or trigger manually:
```bash
gcloud builds submit --config cloudbuild.yaml .
```

### Watch the build:
```bash
# List recent builds
gcloud builds list --limit=5

# Stream build logs
gcloud builds log $(gcloud builds list --limit=1 --format='value(id)')
```

---

## Step 9 — Get Your Website URL

```bash
# Get the Cloud Run service URL
gcloud run services describe az900-study-site \
  --region=us-central1 \
  --format='value(status.url)'
```

Your site will be live at something like:
`https://az900-study-site-xxxxxxxxxx-uc.a.run.app`

---

## Step 10 — (Optional) Add Custom Domain

```bash
# Map custom domain to Cloud Run
gcloud run domain-mappings create \
  --service=az900-study-site \
  --domain=az900.yourdomain.com \
  --region=us-central1
```

Then add the DNS records shown in the output to your domain registrar.

---

## CI/CD Flow Summary

```
Git Push → GitHub → Cloud Build Trigger
         → Build Docker Image (nginx + index.html)
         → Push to Container Registry
         → Deploy to Cloud Run
         → Live URL updated (zero downtime)
```

Every push to `main` branch automatically deploys a new version!

---

## Cost Estimate (GCP Free Tier)

| Service | Free Tier | Cost After |
|---------|-----------|------------|
| Cloud Run | 2M requests/month | ~$0.40/million |
| Cloud Build | 120 build-minutes/day | $0.003/build-min |
| Container Registry | 0.5 GB free | $0.10/GB/month |
| **Estimated total** | **$0/month** for low traffic | Very cheap |

For a study website with low traffic, you'll likely stay within the free tier.

---

## Troubleshooting

```bash
# View Cloud Run logs
gcloud logging read "resource.type=cloud_run_revision AND resource.labels.service_name=az900-study-site" --limit=50

# Check service status
gcloud run services describe az900-study-site --region=us-central1

# List all revisions
gcloud run revisions list --service=az900-study-site --region=us-central1

# Roll back to previous revision
gcloud run services update-traffic az900-study-site \
  --to-revisions=REVISION_NAME=100 \
  --region=us-central1
```

---

## Update the Site

To add more questions or change styling:
1. Edit `index.html`
2. `git add . && git commit -m "Add more questions"`
3. `git push origin main`
4. Cloud Build automatically redeploys! ✅

---

Good luck on your AZ-900 exam! ☁️
