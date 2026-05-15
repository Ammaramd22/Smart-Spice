# Smart Spice Project - Test Documentation Guidelines

This document outlines the standard points and best practices for adding and documenting test cases in the Smart Spice project.

## Key Points for Documenting Test Cases

When adding a new test case, ensure you include the following information (either in docstrings or a separate test plan):

1.  **Test Objective**: Briefly describe what the test is verifying (e.g., "Verify user login with valid credentials").
2.  **Test Category**: Specify if it's a **Unit**, **Widget**, **Integration**, or **ML** test.
3.  **Input Data**: List the specific inputs or payloads used (e.g., `{"spice": "Cinnamon", "lag1": 1500}`).
4.  **Mocking Details**: Mention which external services are mocked (e.g., `MockClient` for HTTP, `MockAuth` for Firebase).
5.  **Expected Outcome**: Clearly state the success criteria (e.g., "Status code 200", "Navigation to Dashboard").
6.  **Assertions**: List the key values being checked (e.g., `assert response.json()['spice'] == 'Cinnamon'`).

## Example Documentation (Python/FastAPI)

```python
def test_predict_next_valid():
    """
    Objective: Verify next month price prediction for a valid spice.
    Input: spice='Cinnamon_rs_per_kg'
    Expected: 200 OK and JSON containing 'prediction_rs_per_kg'.
    """
    response = client.get("/predict_next?spice=Cinnamon_rs_per_kg")
    assert response.status_code == 200
    assert "prediction_rs_per_kg" in response.json()
```

## Example Documentation (Flutter)

```dart
testWidgets('Dashboard shows Price Prediction tile', (tester) async {
  // Objective: Ensure the 'Price Prediction' feature is visible on the dashboard.
  // Setup: Load DashboardScreen widget.
  // Expected: Find text 'Price Prediction'.
  await tester.pumpWidget(MaterialApp(home: DashboardScreen()));
  expect(find.text('Price Prediction'), findsOneWidget);
});
```

## Where to add Tests
- **Backend**: `backend/tests/`
- **Flutter App**: `app/test/unit/` and `app/test/widget/`
- **ML Logic**: `ml_training/`

---
> [!TIP]
> Always run your tests before committing code to ensure no regressions are introduced.
