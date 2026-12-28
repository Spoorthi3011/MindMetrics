"""Recalculate report metrics from published aggregates. Run with Python 3."""
from math import isclose, sqrt

# April 2024 through March 2025. Forecasts rounded to two decimals.
actual = [1938430,1953376,1961373,1957949,1953339,1976247,
          2001683,2006992,2006060,2035148,2121896,2142158]
forecast = [1942566.95,1964175.57,1981779.59,1987217.37,1977387.74,1998565.16,
            2015887.68,2042205.86,2041516.32,2068310.57,2095879.61,2113726.45]
assert len(actual) == len(forecast) == 12
errors = [abs(a - f) for a, f in zip(actual, forecast)]
mae = sum(errors) / len(errors)
naive_mae = 63656.75
checks = {
    'Provider availability (%)': (100 * 403 / 464, 86.85),
    'Detention rate ratio': (11.63 / 3.44, 3.38),
    'SARIMA MAE': (mae, 23621.98),
    'SARIMA RMSE': (sqrt(sum(e**2 for e in errors) / len(errors)), 25441.36),
    'SARIMA MAPE (%)': (100 * sum(e/a for e,a in zip(errors, actual)) / len(errors), 1.17),
    'MAE reduction (%)': (100 * (1 - mae / naive_mae), 62.89),
}
for name, (result, expected) in checks.items():
    if not isclose(result, expected, abs_tol=0.005):
        raise ValueError(f'{name} was {result}, expected {expected}')
    print(f'{name} = {result:,.2f}')
