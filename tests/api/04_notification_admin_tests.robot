*** Settings ***
Resource    ../resources/common.resource
Library     RequestsLibrary

Suite Setup    Create Session With Base URL

*** Test Cases ***

# ─── NOTIFICATION TESTS ─────────────────────────────────

TC29 - List Notifications For Authenticated User
    [Documentation]    Authenticated user can view their notifications
    [Tags]    notifications    happy_path
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    GET On Session    api    /notifications
    ...    headers=${headers}
    Should Be Equal As Integers    ${response.status_code}    200
    Dictionary Should Contain Key    ${response.json()}    notifications
    Dictionary Should Contain Key    ${response.json()}    unread_count

TC30 - List Notifications Without Auth Returns 401
    [Documentation]    Unauthenticated users cannot view notifications
    [Tags]    notifications    security
    ${response}=    GET On Session    api    /notifications
    ...    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    401

TC31 - Mark All Notifications As Read
    [Documentation]    User can mark all notifications as read
    [Tags]    notifications    happy_path
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    POST On Session    api    /notifications/read-all
    ...    headers=${headers}
    Should Be Equal As Integers    ${response.status_code}    200
    # Verify unread count is now 0
    ${check}=    GET On Session    api    /notifications    headers=${headers}
    Should Be Equal As Integers    ${check.json()['unread_count']}    ${0}

TC32 - Send Reminders As Organizer
    [Documentation]    Organizer can send reminders to all confirmed attendees
    [Tags]    notifications    organizer    happy_path
    ${token}=    Get Organizer Token
    ${headers}=    Get Auth Headers    ${token}
    # Get organizer's event
    ${events_response}=    GET On Session    api    /events/my-events
    ...    headers=${headers}
    Should Be Equal As Integers    ${events_response.status_code}    200
    ${events}=    Set Variable    ${events_response.json()['events']}
    Skip If    len($events) == 0    No events found for organizer
    ${event_id}=    Set Variable    ${events[0]['id']}
    ${response}=    POST On Session    api
    ...    /notifications/events/${event_id}/remind
    ...    headers=${headers}
    Should Be Equal As Integers    ${response.status_code}    200
    Dictionary Should Contain Key    ${response.json()}    message

TC33 - Send Reminders As Non-Owner Returns 403
    [Documentation]    Attendees cannot send reminders for events they dont own
    [Tags]    notifications    security    error_handling
    ${org_token}=    Get Organizer Token
    ${org_headers}=    Get Auth Headers    ${org_token}
    ${events_response}=    GET On Session    api    /events/my-events
    ...    headers=${org_headers}
    ${events}=    Set Variable    ${events_response.json()['events']}
    Skip If    len($events) == 0    No events found
    ${event_id}=    Set Variable    ${events[0]['id']}
    # Try with attendee token
    ${att_token}=    Get Attendee Token
    ${att_headers}=    Get Auth Headers    ${att_token}
    ${response}=    POST On Session    api
    ...    /notifications/events/${event_id}/remind
    ...    headers=${att_headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    403

# ─── ADMIN TESTS ────────────────────────────────────────

TC34 - List Pending Events As Admin
    [Documentation]    Admin can view all pending events
    [Tags]    admin    happy_path
    ${token}=    Get Admin Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    GET On Session    api    /admin/events/pending
    ...    headers=${headers}
    Should Be Equal As Integers    ${response.status_code}    200
    Dictionary Should Contain Key    ${response.json()}    events

TC35 - List Pending Events As Non-Admin Returns 403
    [Documentation]    Non-admin users cannot access admin endpoints
    [Tags]    admin    security    error_handling
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    GET On Session    api    /admin/events/pending
    ...    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    403

TC36 - Approve Pending Event As Admin
    [Tags]    admin    happy_path
    ${org_token}=    Get Organizer Token
    ${org_headers}=    Get Auth Headers    ${org_token}
    ${cat_response}=    GET On Session    api    /events/categories
    ${category_id}=    Set Variable    ${cat_response.json()[0]['id']}
    ${body}=    Create Dictionary
    ...    title=Event To Approve
    ...    description=This will be approved
    ...    start_date=2026-10-01T10:00:00
    ...    end_date=2026-10-01T12:00:00
    ...    capacity=${50}
    ...    ticket_price=${0}
    ...    category_id=${category_id}
    ...    is_online=${TRUE}
    ...    online_url=https://zoom.us/j/test
    ${create_response}=    POST On Session    api    /events
    ...    json=${body}    headers=${org_headers}
    ${event_id}=    Set Variable    ${create_response.json()['event']['id']}
    ${token}=    Get Admin Token
    ${headers}=    Get Auth Headers    ${token}
    ${approve_response}=    POST On Session    api
    ...    /admin/events/${event_id}/approve
    ...    headers=${headers}
    Should Be Equal As Integers    ${approve_response.status_code}    200
    Should Be Equal    ${approve_response.json()['event']['status']}    APPROVED

TC37 - Reject Event With Reason
    [Documentation]    Admin can reject an event with a reason
    [Tags]    admin    happy_path
    ${token}=    Get Admin Token
    ${headers}=    Get Auth Headers    ${token}
    # First create and then reject an event
    ${org_token}=    Get Organizer Token
    ${org_headers}=    Get Auth Headers    ${org_token}
    ${cat_response}=    GET On Session    api    /events/categories
    ${category_id}=    Set Variable    ${cat_response.json()[0]['id']}
    ${body}=    Create Dictionary
    ...    title=Event To Be Rejected
    ...    description=This will be rejected
    ...    start_date=2026-09-01T10:00:00
    ...    end_date=2026-09-01T12:00:00
    ...    capacity=50
    ...    category_id=${category_id}
    ...    is_online=${True}
    ...    online_url=https://zoom.us/j/test
    ${create_response}=    POST On Session    api    /events
    ...    json=${body}    headers=${org_headers}
    ${event_id}=    Set Variable    ${create_response.json()['event']['id']}
    # Now reject it
    ${reject_body}=    Create Dictionary    reason=Does not meet our content guidelines
    ${reject_response}=    POST On Session    api
    ...    /admin/events/${event_id}/reject
    ...    json=${reject_body}    headers=${headers}
    Should Be Equal As Integers    ${reject_response.status_code}    200
    Should Be Equal    ${reject_response.json()['event']['status']}    REJECTED

TC38 - List Users As Admin
    [Documentation]    Admin can view all users
    [Tags]    admin    happy_path
    ${token}=    Get Admin Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    GET On Session    api    /admin/users
    ...    headers=${headers}
    Should Be Equal As Integers    ${response.status_code}    200
    Dictionary Should Contain Key    ${response.json()}    users
    Dictionary Should Contain Key    ${response.json()}    total

TC39 - List Users As Non-Admin Returns 403
    [Documentation]    Non-admin cannot access user management
    [Tags]    admin    security    error_handling
    ${token}=    Get Organizer Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    GET On Session    api    /admin/users
    ...    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    403

TC40 - Admin Cannot Deactivate Self
    [Documentation]    Admin cannot deactivate their own account
    [Tags]    admin    error_handling
    ${token}=    Get Admin Token
    ${headers}=    Get Auth Headers    ${token}
    ${users_response}=    GET On Session    api    /admin/users
    ...    headers=${headers}
    ${users}=    Set Variable    ${users_response.json()['users']}
    ${admin_id}=    Set Variable    ${EMPTY}
    FOR    ${user}    IN    @{users}
        ${email}=    Set Variable    ${user['email']}
        Run Keyword If    '${email}' == '${ADMIN_EMAIL}'
        ...    Set Test Variable    ${admin_id}    ${user['id']}
    END
    Skip If    '${admin_id}' == '${EMPTY}'    Admin user not found
    ${response}=    POST On Session    api
    ...    /admin/users/${admin_id}/deactivate
    ...    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    400
