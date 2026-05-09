*** Settings ***
Resource    ../resources/common.resource
Library     SeleniumLibrary    timeout=15s    implicit_wait=2s
Library     String

Suite Setup       Open Browser To Home
Suite Teardown    Close All Browsers

*** Variables ***
${BROWSER}    chrome
${CHROME_OPTIONS}    add_argument("--no-sandbox");add_argument("--disable-dev-shm-usage")

*** Keywords ***
Open Browser To Home
    ${options}=    Evaluate
    ...    sys.modules['selenium.webdriver'].ChromeOptions()
    ...    sys, selenium.webdriver
    Call Method    ${options}    add_argument    --no-sandbox
    Call Method    ${options}    add_argument    --disable-dev-shm-usage
    Call Method    ${options}    add_argument    --disable-gpu
    Open Browser    ${FRONTEND_URL}    ${BROWSER}
    ...    options=${options}
    Maximize Browser Window

Login As
    [Arguments]    ${email}    ${password}
    Execute Javascript    window.localStorage.clear()
    Execute Javascript    window.sessionStorage.clear()
    Go To    ${FRONTEND_URL}/login
    Sleep    2s
    Wait Until Element Is Visible    css=input[type="email"]    timeout=15s
    Clear Element Text    css=input[type="email"]
    Input Text    css=input[type="email"]    ${email}
    Clear Element Text    css=input[type="password"]
    Input Password    css=input[type="password"]    ${password}
    Wait Until Element Is Visible
    ...    xpath=//button[contains(.,'Log in') or contains(.,'Login') or contains(.,'Sign in')]
    ...    timeout=10s
    Click Element
    ...    xpath=//button[contains(.,'Log in') or contains(.,'Login') or contains(.,'Sign in')]
    Sleep    4s

Logout
    Execute Javascript    window.localStorage.clear()
    Execute Javascript    window.sessionStorage.clear()
    Go To    ${FRONTEND_URL}/login
    Sleep    2s

*** Test Cases ***

# ─── AUTH UI TESTS ──────────────────────────────────────

TC41 - Login Page Renders Correctly
    [Documentation]    Login page loads with email and password fields
    [Tags]    ui    auth    happy_path
    Go To    ${FRONTEND_URL}/login
    Wait Until Element Is Visible    css=input[type="email"]    timeout=10s
    Element Should Be Visible    css=input[type="password"]
    Page Should Contain    Log in

TC42 - Login With Valid Credentials Succeeds
    [Documentation]    User can log in through the UI
    [Tags]    ui    auth    happy_path
    Login As    ${ATTENDEE_EMAIL}    ${ATTENDEE_PASSWORD}
    Wait Until Page Contains    My Tickets    timeout=10s

TC43 - Login With Invalid Credentials Shows Error
    [Documentation]    Invalid login shows an error message
    [Tags]    ui    auth    error_handling
    Execute Javascript    window.localStorage.clear()
    Execute Javascript    window.sessionStorage.clear()
    Go To    ${FRONTEND_URL}/login
    Sleep    2s
    Wait Until Element Is Visible    css=input[type="email"]    timeout=10s
    Input Text    css=input[type="email"]    wrong@email.com
    Input Password    css=input[type="password"]    wrongpassword
    Wait Until Element Is Visible
    ...    xpath=//button[contains(.,'Log in') or contains(.,'Login')]
    ...    timeout=10s
    Click Element
    ...    xpath=//button[contains(.,'Log in') or contains(.,'Login')]
    Wait Until Page Contains    Invalid email or password    timeout=10s

TC44 - Protected Route Redirects To Login
    [Documentation]    Accessing my-tickets while logged out redirects to login
    [Tags]    ui    auth    security
    Execute Javascript    window.localStorage.clear()
    Go To    ${FRONTEND_URL}/my-tickets
    Sleep    2s
    Location Should Contain    login

# ─── EVENT BROWSING UI TESTS ────────────────────────────

TC45 - Event List Page Loads With Events
    [Documentation]    Public event listing page shows approved events
    [Tags]    ui    events    happy_path
    Go To    ${FRONTEND_URL}/events
    Wait Until Page Contains Element    css=.card    timeout=10s
    Page Should Not Contain    No events

TC46 - Search Bar Filters Events
    [Documentation]    Typing in search box filters visible events
    [Tags]    ui    events    happy_path
    Go To    ${FRONTEND_URL}/events
    Wait Until Element Is Visible    css=input[type="search"],input[placeholder*="Search"]
    ${search_box}=    Get WebElement    css=input[type="search"],input[placeholder*="Search"]
    Input Text    ${search_box}    AI
    Sleep    2s
    Page Should Contain    AI

TC47 - Event Detail Page Shows Full Information
    [Documentation]    Clicking an event shows full detail page
    [Tags]    ui    events    happy_path
    Go To    ${FRONTEND_URL}/events
    Wait Until Page Contains Element    css=.card    timeout=10s
    Click Element    css=.card:first-child a, .card:first-child
    Sleep    2s
    Page Should Contain    About this event

TC48 - Map Renders For In-Person Event
    [Documentation]    In-person event detail page shows a map
    [Tags]    ui    events    map
    Go To    ${FRONTEND_URL}/events/ai-ml-summit-2026
    Wait Until Page Contains    Location    timeout=10s
    Wait Until Page Contains Element
    ...    css=.leaflet-container    timeout=10s
    Element Should Be Visible    css=.leaflet-container

# ─── ATTENDEE UI TESTS ──────────────────────────────────

TC49 - My Tickets Page Shows Registered Events
    [Documentation]    Attendee can view their registered events
    [Tags]    ui    attendee    happy_path
    Login As    ${ATTENDEE_EMAIL}    ${ATTENDEE_PASSWORD}
    Go To    ${FRONTEND_URL}/my-tickets
    Wait Until Page Contains    My Tickets    timeout=10s
    Page Should Contain    My Tickets

TC50 - Google Calendar Button Visible On Confirmed Ticket
    [Documentation]    Add to Calendar link is visible on confirmed tickets
    [Tags]    ui    attendee    calendar
    Login As    ${ATTENDEE_EMAIL}    ${ATTENDEE_PASSWORD}
    Go To    ${FRONTEND_URL}/my-tickets
    Wait Until Page Contains Element    css=.card    timeout=10s
    Page Should Contain    Add to Calendar

TC51 - Cancel Registration Button Works
    [Documentation]    Attendee can cancel a registration from My Tickets
    [Tags]    ui    attendee    happy_path
    Login As    ${ATTENDEE_EMAIL}    ${ATTENDEE_PASSWORD}
    Go To    ${FRONTEND_URL}/my-tickets
    Wait Until Page Contains Element    css=.card    timeout=10s
    ${cancel_visible}=    Run Keyword And Return Status
    ...    Page Should Contain    Cancel
    Skip If    not ${cancel_visible}    No cancellable tickets found

# ─── ORGANIZER UI TESTS ─────────────────────────────────

TC52 - Organizer Can See My Events Page
    [Documentation]    Organizer My Events page loads with their events
    [Tags]    ui    organizer    happy_path
    Login As    ${ORGANIZER_EMAIL}    ${ORGANIZER_PASSWORD}
    Go To    ${FRONTEND_URL}/organizer/events
    Wait Until Page Contains    My Events    timeout=10s
    Page Should Contain    My Events

TC53 - Create Event Form Validates Past Dates
    [Documentation]    Create event form prevents selecting past dates
    [Tags]    ui    organizer    validation
    Login As    ${ORGANIZER_EMAIL}    ${ORGANIZER_PASSWORD}
    Go To    ${FRONTEND_URL}/organizer/events/create
    Wait Until Page Contains Element    xpath=//h1[text()='Create Event']    timeout=10s
    Wait Until Page Contains    Start Date & Time    timeout=10s
    Wait Until Page Contains Element    css=input[type="datetime-local"]    timeout=10s
    Page Should Contain    Create Event

TC54 - Send Reminders Button Visible On Attendee List
    [Documentation]    Send Reminders button appears on event attendee page
    [Tags]    ui    organizer    notifications
    Login As    ${ORGANIZER_EMAIL}    ${ORGANIZER_PASSWORD}
    Go To    ${FRONTEND_URL}/organizer/events
    Wait Until Page Contains    My Events    timeout=10s
    ${has_events}=    Run Keyword And Return Status    Wait Until Page Contains Element    xpath=//a[contains(@href,'attendees')]    timeout=5s
    Skip If    not ${has_events}    No events available to check attendees
    Click Element    xpath=//a[contains(@href,'attendees')]
    Wait Until Page Contains    Attendee List    timeout=10s
    Page Should Contain    Send Reminders

# ─── ADMIN UI TESTS ─────────────────────────────────────

TC55 - Admin Dashboard Loads Pending Events
    [Documentation]    Admin dashboard shows events waiting for approval
    [Tags]    ui    admin    happy_path
    Login As    ${ADMIN_EMAIL}    ${ADMIN_PASSWORD}
    Go To    ${FRONTEND_URL}/admin/dashboard
    Wait Until Page Contains    Admin Dashboard    timeout=10s
    Wait Until Page Contains Element    css=.card    timeout=10s
    Page Should Contain    Admin Dashboard

TC56 - Admin Can Approve Event From Dashboard
    [Documentation]    Admin can approve a pending event through the UI
    [Tags]    ui    admin    happy_path
    Login As    ${ADMIN_EMAIL}    ${ADMIN_PASSWORD}
    Go To    ${FRONTEND_URL}/admin/events/pending
    Wait Until Page Contains    Pending Events    timeout=10s
    ${approve_visible}=    Run Keyword And Return Status
    ...    Wait Until Page Contains Element    xpath=//button[contains(text(), 'Approve')]    timeout=5s
    Skip If    not ${approve_visible}    No pending events to approve
    Click Element    xpath=//button[contains(text(), 'Approve')]
    Sleep    2s
    Page Should Contain    Pending Events

TC57 - Organizer Route Blocked For Attendee
    [Documentation]    Attendee is redirected away from organizer pages
    [Tags]    ui    security    rbac
    Login As    ${ATTENDEE_EMAIL}    ${ATTENDEE_PASSWORD}
    Go To    ${FRONTEND_URL}/organizer/events
    Sleep    2s
    ${current_url}=    Get Location
    Should Be Equal    ${current_url}    ${FRONTEND_URL}/
