# RetailFlow – Simple dbt Analytics Engineering Project

RetailFlow is a simple e-commerce analytics project built with dbt and PostgreSQL.

## Project Goals

- Transform raw e-commerce data into analytics-ready models.
- Build reusable and maintainable SQL transformations.
- Implement data quality tests.
- Document models and data lineage.
- Practice incremental models and production-oriented workflows.

## Architecture

```text
Raw Data (PostgreSQL)
        |
        v
Staging Models
        |
        v
Intermediate Models
        |
        v
Analytics Marts
        |
        v
Business Intelligence
```

## Technology Stack

- **PostgreSQL**
- **dbt Core**
- **SQL**
- **Python**
- **Git & GitHub**

## Project Structure

The dbt project is located in `retailflow_analystics/`.

## Getting Started

1. Install dbt Core and the PostgreSQL adapter.
2. Configure your local dbt profile.
3. Navigate to the project directory:
   ```bash
   cd retailflow_analystics/
   ```
4. Install dependencies:
   ```bash
   dbt deps
   ```
5. Run models and tests:
   ```bash
   dbt build
   ```