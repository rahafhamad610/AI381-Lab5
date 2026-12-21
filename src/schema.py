"""The data contract for the churn model: one place that says which columns the model needs."""

import pandas as pd

NUMERIC = ["tenure_months", "monthly_charges", "support_calls"]
CATEGORICAL = ["contract", "internet_service"]
FEATURES = NUMERIC + CATEGORICAL
TARGET = "churn"


class SchemaError(ValueError):
    """Raised when a data file does not match the contract."""


def validate(df: pd.DataFrame, need_target: bool = True) -> pd.DataFrame:
    """Check for missing input columns before training or prediction."""
    required = FEATURES + ([TARGET] if need_target else [])
    missing = [c for c in required if c not in df.columns]
    if missing:
        raise SchemaError(f"Schema check failed: missing columns {missing}. Columns found: {list(df.columns)}")
    return df
