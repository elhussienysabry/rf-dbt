FROM apache/airflow:3.3.2-python3.12

# Create an isolated Python environment for dbt
RUN python -m venv /home/airflow/dbt-venv

# Install dbt independently from Airflow constraints
RUN /home/airflow/dbt-venv/bin/pip install --no-cache-dir \
    "dbt-core==1.12.8" \
    "dbt-postgres==1.11.0"
