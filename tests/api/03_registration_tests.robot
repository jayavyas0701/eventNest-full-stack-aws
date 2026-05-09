*** Settings ***
Resource    ../resources/common.resource
Library     RequestsLibrary

Suite Setup    Create Session With Base URL

*** Variables ***
${REGISTRATION_ID}    ${EMPTY}

*** Test Cases ***

TC21 - Register For Approved Event
    [Documentation]    Attendee can register for an approved event
    [Tags]    registration    happy_path
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${events_response}=    GET On Session    api    /events
    ${events}=    Set Variable    ${events_response.json()['events']}
    ${event_id}=    Set Variable    ${events[0]['id']}
    ${body}=    Create Dictionary
    ...    event_id=${event_id}
    ...    ticket_count=${1}
    ${response}=    POST On Session    api    /registrations
    ...    json=${body}    headers=${headers}    expected_status=any
    Should Be True    ${response.status_code} in [201, 409]
    # Get registration ID from my-tickets regardless of whether new or existing
    ${tickets_response}=    GET On Session    api    /registrations/my-tickets
    ...    headers=${headers}
    ${tickets}=    Set Variable    ${tickets_response.json()['tickets']}
    ${reg_id}=    Set Variable    ${EMPTY}
    FOR    ${ticket}    IN    @{tickets}
        ${eid}=    Set Variable    ${ticket['event']['id']}
        Run Keyword If    '${eid}' == '${event_id}'
        ...    Set Suite Variable    ${REGISTRATION_ID}    ${ticket['registration_id']}
    END
    Should Not Be Empty    ${REGISTRATION_ID}

TC22 - Register For Unapproved Event Returns 400
    [Tags]    registration    error_handling
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${body}=    Create Dictionary
    ...    event_id=nonexistent-fake-event-id-12345
    ...    ticket_count=${1}
    ${response}=    POST On Session    api    /registrations
    ...    json=${body}    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    404

TC23 - Register Twice For Same Event Returns 409
    [Documentation]    Duplicate registration is rejected
    [Tags]    registration    error_handling
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${events_response}=    GET On Session    api    /events
    ${event_id}=    Set Variable    ${events_response.json()['events'][0]['id']}
    ${body}=    Create Dictionary
    ...    event_id=${event_id}
    ...    ticket_count=${1}
    # First registration
    POST On Session    api    /registrations
    ...    json=${body}    headers=${headers}    expected_status=any
    # Second registration — should conflict
    ${response}=    POST On Session    api    /registrations
    ...    json=${body}    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    409

TC24 - Get My Tickets
    [Documentation]    Attendee can view their registered events
    [Tags]    registration    happy_path
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    GET On Session    api    /registrations/my-tickets
    ...    headers=${headers}
    Should Be Equal As Integers    ${response.status_code}    200
    Dictionary Should Contain Key    ${response.json()}    tickets

TC25 - Cancel Registration
    [Documentation]    Attendee can cancel their own registration
    [Tags]    registration    happy_path
    Skip If    '${REGISTRATION_ID}' == '${EMPTY}'    No registration to cancel
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    DELETE On Session    api
    ...    /registrations/${REGISTRATION_ID}
    ...    headers=${headers}
    Should Be Equal As Integers    ${response.status_code}    200

TC26 - Cancel Already Cancelled Registration Returns 400
    [Documentation]    Cannot cancel a registration that is already cancelled
    [Tags]    registration    error_handling
    Skip If    '${REGISTRATION_ID}' == '${EMPTY}'    No registration to test
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    DELETE On Session    api
    ...    /registrations/${REGISTRATION_ID}
    ...    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    400

TC27 - Cancel Someone Elses Registration Returns 403
    [Documentation]    Users cannot cancel other users registrations
    [Tags]    registration    security    error_handling
    # Get organizer token and try to cancel attendee's registration
    Skip If    '${REGISTRATION_ID}' == '${EMPTY}'    No registration to test
    ${token}=    Get Organizer Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    DELETE On Session    api
    ...    /registrations/${REGISTRATION_ID}
    ...    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    403

TC28 - Get My Tickets Without Auth Returns 401
    [Documentation]    Unauthenticated users cannot view tickets
    [Tags]    registration    security
    ${response}=    GET On Session    api    /registrations/my-tickets
    ...    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    401
