# EventNest — Robot Framework Test Suite

## Overview
Full regression test suite covering all 12 project features.
- **40 API tests** — auth, events, registrations, notifications, admin
- **17 UI tests** — browser automation via SeleniumLibrary

## Setup

```bash
# Install dependencies (inside your backend venv)
pip install -r tests/requirements.txt

# Install ChromeDriver (auto-managed)
pip install webdriver-manager
```

## Running Tests

```bash
# Run ALL tests
robot --outputdir tests/results tests/

# Run only API tests
robot --outputdir tests/results tests/api/

# Run only UI tests
robot --outputdir tests/results tests/ui/

# Run by tag
robot --outputdir tests/results --include happy_path tests/
robot --outputdir tests/results --include error_handling tests/
robot --outputdir tests/results --include security tests/

# Run single file
robot --outputdir tests/results tests/api/01_auth_tests.robot
```

## Test Tags
- `happy_path` — core functionality working correctly
- `error_handling` — invalid inputs and edge cases
- `security` — authentication and authorization checks
- `rbac` — role-based access control
- `validation` — input validation rules

## Test Accounts (from seed.py)
| Role | Email | Password |
|------|-------|----------|
| Admin | aniket.naik.anil@gmail.com | password123 |
| Organizer | organizer1@eventnest.com | password123 |
| Attendee | attendee1@eventnest.com | password123 |

## Prerequisites
- Backend running on http://localhost:5000
- Frontend running on http://localhost:5173
- Database seeded with test data (`python seed.py`)
- Chrome browser installed

## Results
After running, open `tests/results/report.html` in your browser
for a full test report with pass/fail details.
