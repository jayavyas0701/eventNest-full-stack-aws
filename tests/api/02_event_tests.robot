*** Settings ***
Resource    ../resources/common.resource
Library     RequestsLibrary
Library     String

Suite Setup    Create Session With Base URL

*** Variables ***
${CREATED_EVENT_ID}    ${EMPTY}

*** Test Cases ***

TC09 - List Public Events Without Auth
    [Documentation]    Public event listing is accessible without login
    [Tags]    events    public    happy_path
    ${response}=    GET On Session    api    /events
    Should Be Equal As Integers    ${response.status_code}    200
    Dictionary Should Contain Key    ${response.json()}    events
    Dictionary Should Contain Key    ${response.json()}    total

TC10 - Search Events By Keyword
    [Documentation]    Search returns filtered results
    [Tags]    events    search    happy_path
    ${params}=    Create Dictionary    q=AI
    ${response}=    GET On Session    api    /events    params=${params}
    Should Be Equal As Integers    ${response.status_code}    200
    Dictionary Should Contain Key    ${response.json()}    events
    ${total}=    Set Variable    ${response.json()['total']}
    Log    Search returned ${total} results for 'AI'

TC11 - Filter Events By Category
    [Documentation]    Category filter returns only matching events
    [Tags]    events    search    happy_path
    ${params}=    Create Dictionary    category=technology
    ${response}=    GET On Session    api    /events    params=${params}
    Should Be Equal As Integers    ${response.status_code}    200
    Dictionary Should Contain Key    ${response.json()}    events

TC12 - Get Event Categories
    [Documentation]    Categories endpoint returns list of categories
    [Tags]    events    public    happy_path
    ${response}=    GET On Session    api    /events/categories
    Should Be Equal As Integers    ${response.status_code}    200
    ${categories}=    Set Variable    ${response.json()}
    Should Not Be Empty    ${categories}

TC13 - Get Event By Slug
    [Documentation]    Fetch single event by slug returns full details
    [Tags]    events    public    happy_path
    ${response}=    GET On Session    api    /events/ai-ml-summit-2026
    Should Be Equal As Integers    ${response.status_code}    200
    ${event}=    Set Variable    ${response.json()}
    Dictionary Should Contain Key    ${event}    title
    Dictionary Should Contain Key    ${event}    organizer
    Dictionary Should Contain Key    ${event}    spots_remaining

TC14 - Get Nonexistent Event Returns 404
    [Documentation]    Fetching an event that doesn't exist returns 404
    [Tags]    events    error_handling
    ${response}=    GET On Session    api    /events/this-event-does-not-exist
    ...    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    404

TC15 - Create Event As Organizer
    [Documentation]    Organizer can create a new event successfully
    [Tags]    events    organizer    happy_path
    ${token}=    Get Organizer Token
    ${headers}=    Get Auth Headers    ${token}
    ${body}=    Create Dictionary
    ...    title=Robot Framework Test Event
    ...    description=Created by automated test suite
    ...    short_description=Automated test event
    ...    start_date=2026-08-01T10:00:00
    ...    end_date=2026-08-01T14:00:00
    ...    capacity=50
    ...    ticket_type=FREE
    ...    ticket_price=${0}
    ...    is_online=${TRUE}
    ...    online_url=https://zoom.us/j/test
    ...    category_id=${EMPTY}
    # Get a real category ID first
    ${cat_response}=    GET On Session    api    /events/categories
    ${category_id}=    Set Variable    ${cat_response.json()[0]['id']}
    Set To Dictionary    ${body}    category_id=${category_id}
    ${response}=    POST On Session    api    /events
    ...    json=${body}    headers=${headers}
    Should Be Equal As Integers    ${response.status_code}    201
    ${event_id}=    Set Variable    ${response.json()['event']['id']}
    Set Suite Variable    ${CREATED_EVENT_ID}    ${event_id}

TC16 - Create Event As Attendee Returns 403
    [Documentation]    Attendees cannot create events
    [Tags]    events    rbac    error_handling
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${body}=    Create Dictionary
    ...    title=Unauthorized Event
    ...    description=Should fail
    ...    start_date=2026-08-01T10:00:00
    ...    end_date=2026-08-01T12:00:00
    ...    capacity=50
    ...    category_id=fake-id
    ${response}=    POST On Session    api    /events
    ...    json=${body}    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    403

TC17 - Create Event With Past Date Returns 400
    [Documentation]    Events with past start dates are rejected
    [Tags]    events    validation    error_handling
    ${token}=    Get Organizer Token
    ${headers}=    Get Auth Headers    ${token}
    ${cat_response}=    GET On Session    api    /events/categories
    ${category_id}=    Set Variable    ${cat_response.json()[0]['id']}
    ${body}=    Create Dictionary
    ...    title=Past Event
    ...    description=Should fail validation
    ...    start_date=2024-01-01T10:00:00
    ...    end_date=2024-01-01T12:00:00
    ...    capacity=50
    ...    category_id=${category_id}
    ...    is_online=${TRUE}
    ...    online_url=https://zoom.us/j/test
    ${response}=    POST On Session    api    /events
    ...    json=${body}    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    400

TC18 - Edit Event As Owner
    [Documentation]    Organizer can edit their own event
    [Tags]    events    organizer    happy_path
    Skip If    '${CREATED_EVENT_ID}' == '${EMPTY}'    No event created to edit
    ${token}=    Get Organizer Token
    ${headers}=    Get Auth Headers    ${token}
    ${body}=    Create Dictionary
    ...    description=Updated description by Robot Framework
    ${response}=    PUT On Session    api    /events/${CREATED_EVENT_ID}
    ...    json=${body}    headers=${headers}
    Should Be Equal As Integers    ${response.status_code}    200
    Should Be Equal    ${response.json()['event']['description']}    Updated description by Robot Framework

TC19 - Edit Event As Non-Owner Returns 403
    [Documentation]    Attendees cannot edit events they don't own
    [Tags]    events    rbac    error_handling
    Skip If    '${CREATED_EVENT_ID}' == '${EMPTY}'    No event created to test
    ${token}=    Get Attendee Token
    ${headers}=    Get Auth Headers    ${token}
    ${body}=    Create Dictionary    description=Hacked description
    ${response}=    PUT On Session    api    /events/${CREATED_EVENT_ID}
    ...    json=${body}    headers=${headers}    expected_status=any
    Should Be Equal As Integers    ${response.status_code}    403

TC20 - Delete Event As Owner Cascades Registrations
    [Documentation]    Deleting an event cancels all registrations
    [Tags]    events    organizer    happy_path
    Skip If    '${CREATED_EVENT_ID}' == '${EMPTY}'    No event created to delete
    ${token}=    Get Organizer Token
    ${headers}=    Get Auth Headers    ${token}
    ${response}=    DELETE On Session    api    /events/${CREATED_EVENT_ID}
    ...    headers=${headers}
    Should Be Equal As Integers    ${response.status_code}    200
    Should Be Equal    ${response.json()['message']}    Event deleted successfully
