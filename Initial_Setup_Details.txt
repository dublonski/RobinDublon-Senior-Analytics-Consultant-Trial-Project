Summary of Completed Setup Steps
Located the project repository: Confirmed the cloned trial project directory sits at ~/projects/RobinDublon-Senior-Analytics-Consultant-Trial-Project on your penguin Linux environment.

Created ~/.dbt/profiles.yml: Created the hidden .dbt folder in your home directory (~/.dbt) and configured profiles.yml with the trial_project profile targeting BigQuery (method: oauth, project: rittmananalyticstrialproject, dataset: trial_dev, location: EU, threads: 4, timeout_seconds: 300).

Authenticated with Google Cloud: Ran gcloud auth application-default login to save Application Default Credentials locally at ~/.config/gcloud/application_default_credentials.json.

Installed python3.13-venv and set up a virtual environment: Installed the missing python3.13-venv package via apt (sudo apt update && sudo apt install -y python3.13-venv), removed the incomplete .venv directory, created a fresh .venv inside the project folder, and activated it.

Installed dbt-bigquery: Upgraded pip inside .venv and installed dbt-bigquery along with its dependencies.

Created dbt_project.yml and set the environment variable: Created dbt_project.yml in the project root configured for trial_project, exported DBT_BIGQUERY_PROJECT=rittmananalyticstrialproject in your shell session, and verified connectivity with dbt debug (Connection test: [OK connection ok]) and dbt compile.
