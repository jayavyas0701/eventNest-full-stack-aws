*** Settings ***
Resource    ../resources/common.resource
Library     RequestsLibrary
Library     String

Suite Setup    Create Session With Base URL

*** Variables ***
${UNIQUE_EMAIL}    test_${EMPTY}

*** Test Cases ***

# ─── SIGNUP TESTS ───────────────────────────────────────

TC01 - Signup With Valid Data
    [Documentation]    New user can sign up successfully
    [Tags]    auth    signup    happy_path
    ${random}=    Generate Random String    6    [LOWER]
    ${email}=    Set Variable    test_${random}@test.com
    ${body}=    Create Dictionary
    ...    email=${email}
    ...    password=Test1234!
    ...    first_name=Test
    ...    last_name=User
    ...    role=ATTENDEE
    ${response}=    POST On Session    api    /auth/signup    json=${body}
    Should Be Equal As Integers    ${response.status_code}    201

TC02 - Signup With Duplicate Email Returns 409
    [Documentation]    Signing up with an existing email returns conflict
    [Tags]    auth    signup    error_handling
    ${body}=    Create Dictionary
    ...    email=${ATTENDEE_EMAIL}
    ...    password=Test1234!
    ...    firstName=Test
    ...    lastName=User
    ...    role=ATTENDEE
    ${response}=    POST On Session    api    /auth/signup    json=${body}
    ...    expected_status=any
    Should Be True    ${response.status_code} in [400, 409]

TC03 - Signup With Missing Fields Returns 400
    [Documentation]    Signup without required fields returns bad request
    [Tags]    auth    signup    error_handling
    ${body}=    Create Dictionary    email=incomplete@test.com
    ${response}=    POST On Session    api    /auth/signup    json=${body}
    ...    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    400

TC04 - Login With Valid Credentials
    [Documentation]    Existing user can log in and receive a JWT token
    [Tags]    auth    login    happy_path
    ${body}=    Create Dictionary
    ...    email=${ATTENDEE_EMAIL}
    ...    password=${ATTENDEE_PASSWORD}
    ${response}=    POST On Session    api    /auth/login    json=${body}
    Should Be Equal As Integers    ${response.status_code}    200
    Dictionary Should Contain Key    ${response.json()}    access_token
    ${token}=    Set Variable    ${response.json()['access_token']}
    Should Not Be Empty    ${token}

TC05 - Login With Wrong Password Returns 401
    [Documentation]    Login with incorrect password is rejected
    [Tags]    auth    login    error_handling
    ${body}=    Create Dictionary
    ...    email=${ATTENDEE_EMAIL}
    ...    password=wrongpassword
    ${response}=    POST On Session    api    /auth/login    json=${body}
    ...    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    401

TC06 - Login With Nonexistent Email Returns 401
    [Documentation]    Login with email that doesn't exist is rejected
    [Tags]    auth    login    error_handling
    ${body}=    Create Dictionary
    ...    email=nobody@nowhere.com
    ...    password=password123
    ${response}=    POST On Session    api    /auth/login    json=${body}
    ...    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    401

TC07 - Access Protected Route Without Token Returns 401
    [Documentation]    Protected routes reject requests with no JWT
    [Tags]    auth    security
    ${response}=    GET On Session    api    /registrations/my-tickets
    ...    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    401

TC08 - Attendee Cannot Access Organizer Routes
    [Documentation]    Role-based access prevents attendees from organizer routes
    [Tags]    auth    rbac    error_handling
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${body}=    Create Dictionary
    ...    title=Unauthorized Event
    ...    description=Should not be created
    ...    start_date=2026-06-01T10:00:00
    ...    end_date=2026-06-01T12:00:00
    ...    capacity=100
    ...    category_id=fake-id
    ${response}=    POST On Session    api    /events    json=${body}
    ...    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    403
